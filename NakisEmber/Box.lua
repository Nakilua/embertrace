-- Embertrace: what nobody is reading stays folded.
-- The guides of every zone and the ways through every dungeon are many thousands of small tables, about 2.8 MB, and
-- you follow one of them at a time. So while you log in the game itself folds each into a short piece of text (its own
-- C_EncodingUtil: a table to letters, the letters pressed), and it opens again, whole, the moment anything asks for it:
-- a seventh of a thousandth of a second for a guide. One nobody asked for between two looks (B.EVERY) is put by, still
-- whole; asked for by the next look it is simply back, else it is let go (the "second chance" way of keeping a cache).
-- Where the game can't fold, nothing is folded and all stays as it was. Each text is opened once on the spot and compared,
-- word for word, with what went in: one that isn't the same stays unfolded.
--   B.fold(owner, { "steps" }, back)   folds owner.steps and whatever else is named; back(owner) runs each time it is open again
--   B.ask(owner, "steps")              for an owner with a metatable of its own: its __index asks here
--   B.warm(list, "steps", fn)          opens the closed ones of a list one in a frame, then runs fn
--   B.gone(fn)                         fn(owner) when one is let go: drop what you kept of its insides
-- Never write into what may be folded: the next to ask gets it as it was put in.

local _, NR = ...
if NR.twin then return end
local B = {}
NR.box = B
B.EVERY = 20                -- seconds between two looks at what is open
-- how many are folded, how often one was opened from its text, and the milliseconds each took (the self-test reads them)
B.folded, B.opened, B.foldMs, B.openMs = 0, 0, 0, 0
local clock = debugprofilestop or function() return 0 end

local kept = setmetatable({}, { __mode = "k" })     -- [owner] = { has = { [name] = true }, text, back, was = put by, soft = let go }
local out = {}                                      -- [owner] = true: open or put by, not let go yet
local WEAK = { __mode = "v" }

-- (the game's own four, held from the moment they were tried: what another addon hangs in their place later is not used)
local write, read, press, unpress
local function shut(t) return press(write(t)) end
function B.open(text) return read(unpress(text)) end
local function alike(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for k, v in pairs(a) do if not alike(v, b[k]) then return false end end
	for k in pairs(b) do if a[k] == nil then return false end end
	return true
end
B.alike = alike

-- Everything our data holds, in one small table: whole and broken numbers, big ones, words with letters of other
-- languages, lists, lists with names beside them, numbers as names, nothing at all.
local TRY = { { k = "accept", q = 86667, pos = { 1432, 36.4, 48.2 }, w = 27000300150, text = "Accept \"Zürück\" from Mor'dan\n", bc = true, no = false },
	{ kind = "main", 69.6, 60, 68.05, -0.1, 0 }, { [310] = { 1 }, [16] = { 2 } }, { [2] = true, [3] = true }, {}, "", { { {} } }, 65535, 0.001 }
local able
function B.able()
	if able == nil then
		local E = C_EncodingUtil
		if E then write, read, press, unpress = E.SerializeCBOR, E.DeserializeCBOR, E.CompressString, E.DecompressString end
		able = write ~= nil and read ~= nil and press ~= nil and unpress ~= nil
		if able then
			local ok, same = pcall(function()
				local text = shut(TRY)
				return type(text) == "string" and alike(TRY, B.open(text))
			end)
			able = ok and same or false
		end
	end
	return able
end

local gone = {}
function B.gone(fn) gone[#gone + 1] = fn end

local waiting, look = false, nil
local function again()
	if waiting then return end
	waiting = true
	C_Timer.After(B.EVERY, look)
end
B.stir = again      -- (another guide is yours now: the one before it may go)
-- the guide you follow is never put by, nor what B.keep(owner) says is wanted all the time just now (Road.lua; its second
-- answer: only for as long as you look at something, so it is asked again at the next look)
local function held(owner)
	if NR.guide ~= nil and NR.guide.route == owner then return true end
	if B.keep ~= nil then return B.keep(owner) end
	return false
end

look = NR.timed(function()
	waiting = false
	local all, left, more = {}, {}, false
	for owner in pairs(out) do all[#all + 1] = owner end
	for _, owner in ipairs(all) do
		local e = kept[owner]
		local stays, brief = held(owner)
		if stays then more = more or brief or false
		elseif not e.was then
			e.was, more = {}, true
			for name in pairs(e.has) do e.was[name] = rawget(owner, name) rawset(owner, name, nil) end
		else
			-- (whoever still holds one of them and asks again gets that very one, not a second copy)
			e.soft, e.was, out[owner] = setmetatable(e.was, WEAK), nil, nil
			left[#left + 1] = owner
		end
	end
	if more then again() end
	-- (told when all is put away and the next look is set: a listener that fails can't leave the rest lying open)
	for _, owner in ipairs(left) do for _, fn in ipairs(gone) do fn(owner) end end
end, false)
B.look = look

function B.ask(owner, name)
	local e = kept[owner]
	if not (e and e.has[name]) then return nil end
	local was, soft, fresh, got = e.was, e.soft, nil, {}
	for n in pairs(e.has) do
		local v = was and was[n]
		if v == nil then v = soft and soft[n] end
		if v == nil then
			if not fresh then
				local at = clock()
				local ok, t = pcall(B.open, e.text)
				fresh, B.opened, B.openMs = ok and type(t) == "table" and t or {}, B.opened + 1, B.openMs + clock() - at
			end
			v = fresh[n]
			-- (it can't be: it opened well when it was folded. Rather nothing for this once than an error; the next to ask tries again)
			if v == nil then
				if not B.broken then B.broken = true NR.say("One of the guides didn't open. Type /reload to bring it back.") end
				return {}
			end
		end
		got[n] = v
	end
	for n, v in pairs(got) do rawset(owner, n, v) end
	e.was, e.soft, out[owner] = nil, nil, true
	if e.back then e.back(owner) end
	again()
	return rawget(owner, name)
end

local asks = { __index = function(owner, name) return B.ask(owner, name) end }
-- `stay`: it is open now and may be in use, so it only gets its text; the looks put it by like any other.
-- -> true when it is folded
function B.fold(owner, names, back, stay)
	if kept[owner] then return true end
	if not B.able() then return false end
	local t, has = {}, {}
	for _, n in ipairs(names) do
		local v = rawget(owner, n)
		if v ~= nil then t[n], has[n] = v, true end
	end
	if not next(has) then return false end
	local at, text = clock(), nil
	local ok, same = pcall(function()
		text = shut(t)
		return type(text) == "string" and alike(t, B.open(text))
	end)
	B.foldMs = B.foldMs + clock() - at
	if not (ok and same) then B.odd = (B.odd or 0) + 1 return false end
	kept[owner], B.folded = { has = has, text = text, back = back }, B.folded + 1
	if not getmetatable(owner) then setmetatable(owner, asks) end
	if stay then out[owner] = true again()
	else for n in pairs(has) do rawset(owner, n, nil) end end
	return true
end
function B.isFolded(owner) return kept[owner] ~= nil end

-- Opens the ones of `list` that are closed, one in a frame, then runs fn: for what looks through many at once.
-- Whoever asks meanwhile stands behind it in the same line, so it is never two in a frame.
local line, first, last, going, step = {}, 1, 0, false, nil
step = NR.timed(function()
	going = false
	while first <= last do
		local at = line[first]
		line[first], first = nil, first + 1
		local fn = type(at) == "function"
		if fn or rawget(at[1], at[2]) == nil and kept[at[1]] then
			going = true
			C_Timer.After(0, step)
			if fn then at() else B.ask(at[1], at[2]) end
			return
		end
	end
end, false)
function B.warm(list, name, fn)
	for _, owner in ipairs(list) do last = last + 1 line[last] = { owner, name } end
	if fn then last = last + 1 line[last] = fn end
	if not going and first <= last then going = true C_Timer.After(0, step) end
end
