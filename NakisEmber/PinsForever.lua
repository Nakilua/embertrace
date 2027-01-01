-- The quest shade on Forever World Map.
-- Where it is installed, the map key opens
-- Forever World Map, not Blizzard's map. That map only borrows what other addons put on Blizzard's
-- (hidden) map: it copied our whole-map shade as if it were one icon, so it came out the wrong size
-- at most zooms, stayed as it was until the map looked again, never changed in a fight, and the
-- hover that names a quest did nothing there.
-- So with Forever World Map loaded, the shade is drawn on its map directly, under its marks:
--   * where a zone sits on its map is learned from a few see-through marks of ours, handed to it
--     through its own public list (ForeverWorldMapAPI.AddPin) at known places of the zone;
--   * where its map is panned and zoomed to is read off the marks it has drawn, which it places
--     against its view's top left corner;
--   * the pointer: its own ForeverWorldMapAPI.GetCursorMapPosition says which zone and where.
-- Nothing of its is changed or hooked. When any of that can't be read (an older or newer version
-- of it), nothing is drawn here and its own copy stays, as before.
-- Cost: nothing runs while its map is shut (our frame hides with its view). While open, two
-- marks' places are read a frame; the shade itself is laid out once per change of quests or zone.

local _, NR = ...
if NR.twin then return end
if not NR.around("ForeverWorldMap") then return end
local P = NR.pins
local F = {}
P.fwm = F

F.OWNER = "Embertrace"
F.GRID = { 0, 0.25, 0.5, 0.75, 1 }       -- see-through marks per zone, along each side
F.BASE = 1000                            -- the shade is laid out once at this width, then scaled
F.SCAN_EVERY = 0.5                       -- seconds between fresh looks for marks to read the view off
F.ANCHOR = "Interface\\Buttons\\WHITE8X8"

local anchored = {}                      -- [uiMap] = true: its see-through marks are handed over
local zoneAt = {}                        -- [uiMap] = { u0, du, v0, dv }: zone 0-1 to its map's units
local layerHost, viewport                -- its marks' layer and the view they are placed against
local refs = {}                          -- a few of its marks to read the view off, between scans
local over, sh                           -- our frame over its view, and the shade inside it
local dressedFor, dressedWork            -- what the shade was laid out for

function F.api()
	local a = rawget(_G, "ForeverWorldMapAPI")
	if type(a) == "table" and type(a.AddPin) == "function" and type(a.IsShown) == "function"
		and type(a.GetShownMapID) == "function" then return a end
	return nil
end

-- the key of a see-through mark, and back: "s<map>:<i>:<j>"
local function anchorKey(m, i, j) return ("s%d:%d:%d"):format(m, i, j) end
function F.readKey(id)
	if type(id) ~= "string" or id:sub(1, #F.OWNER) ~= F.OWNER then return nil end
	local m, i, j = id:match("s:s(%d+):(%d+):(%d+)$")
	if not m then return nil end
	return tonumber(m), F.GRID[tonumber(i)], F.GRID[tonumber(j)]
end

function F.anchor(m)
	local api = F.api()
	if not (api and m) or anchored[m] then return end
	anchored[m] = true
	for i, x in ipairs(F.GRID) do
		for j, y in ipairs(F.GRID) do
			pcall(api.AddPin, F.OWNER, anchorKey(m, i, j), { uiMapID = m, x = x, y = y, icon = F.ANCHOR,
				size = 8, color = { 0, 0, 0, 0 }, alwaysShow = true })
		end
	end
end

-- its marks' layer: a frame whose children carry `entry` (what the mark is) and `layerFrame`
local function isMark(f) return type(f) == "table" and type(rawget(f, "entry")) == "table" and rawget(f, "layerFrame") ~= nil end
local function kids(f)
	if not (f and f.GetChildren) then return {} end
	return { f:GetChildren() }
end
local function findLayer()
	if layerHost then return layerHost end
	local win = rawget(_G, "ForeverWorldMapWindow")
	for _, c in ipairs(kids(win)) do
		for _, d in ipairs(kids(c)) do
			for _, e in ipairs(kids(d)) do
				if isMark(e) then layerHost, viewport = d, c return d end
			end
		end
	end
	return nil
end
F.findLayer = findLayer

-- where a mark sits in the view (its centre, from the view's top left, in the view's units)
local function placeOf(pin)
	if not (pin.IsShown and pin:IsShown()) then return nil end
	local _, rel, _, ox, oy = pin:GetPoint(1)
	if rel ~= viewport or not ox then return nil end
	local sc = pin:GetScale() or 1
	return ox * sc, -oy * sc
end

-- A fresh look at its marks: learns where zones sit from ours, keeps a few marks to read the view off.
function F.scan()
	local host = findLayer()
	for k in pairs(refs) do refs[k] = nil end
	if not host then return false end
	local seen = {}                          -- [map] = { {x01, y01, u, v}, ... } from our see-through marks
	local mine, others = {}, {}
	for _, pin in ipairs(kids(host)) do
		local e = isMark(pin) and pin.entry
		if e and type(e.u) == "number" and type(e.v) == "number" and not e.spread and placeOf(pin) then
			local m, x, y = F.readKey(e.id)
			if m then
				local l = seen[m] or {}
				seen[m] = l
				l[#l + 1] = { x, y, e.u, e.v }
				mine[#mine + 1] = { pin = pin, e = e }
			elseif #others < 12 then
				others[#others + 1] = { pin = pin, e = e }
			end
		end
	end
	-- two marks far apart read the view best; ours first (they never spread)
	local pool = mine
	if #pool < 2 then for _, o in ipairs(others) do pool[#pool + 1] = o end end
	local best = -1
	for a = 1, math.min(#pool, 25) do
		for b = a + 1, math.min(#pool, 25) do
			local d = (pool[a].e.u - pool[b].e.u) ^ 2 + (pool[a].e.v - pool[b].e.v) ^ 2
			if d > best then best, refs[1], refs[2] = d, pool[a], pool[b] end
		end
	end
	if best <= 0 then refs[1], refs[2] = nil, nil end
	for m, l in pairs(seen) do
		if not zoneAt[m] then
			local a, bx, by
			for _, s in ipairs(l) do
				a = a or s
				if s[1] ~= a[1] then bx = s end
				if s[2] ~= a[2] then by = s end
			end
			if a and bx and by then
				local du = (bx[3] - a[3]) / (bx[1] - a[1])
				local dv = (by[4] - a[4]) / (by[2] - a[2])
				zoneAt[m] = { a[3] - a[1] * du, du, a[4] - a[2] * dv, dv }
			end
		end
	end
	return #refs == 2
end

-- the view: its map units to the view's -> k, u, v (view x = (mapU - u) * k)
function F.view()
	local r1, r2 = refs[1], refs[2]
	if not (r1 and r2) or r1.pin.entry ~= r1.e or r2.pin.entry ~= r2.e then return nil end
	local x1, y1 = placeOf(r1.pin)
	local x2, y2 = placeOf(r2.pin)
	if not (x1 and x2) then return nil end
	local du, dv = r1.e.u - r2.e.u, r1.e.v - r2.e.v
	local k
	if math.abs(du) >= math.abs(dv) and du ~= 0 then k = (x1 - x2) / du
	elseif dv ~= 0 then k = (y1 - y2) / dv end
	if not k or k <= 0 then return nil end
	return k, r1.e.u - x1 / k, r1.e.v - y1 / k
end

-- which zone's shade to show: the zone in view, else where you are
function F.zone()
	local api = F.api()
	local m = api and api.GetShownMapID()
	m = m and P.zoneOf(m)
	if not (m and F.isZone(m)) then m = NR.travel and NR.travel.where() end
	return m
end
local zoneKind = {}
function F.isZone(m)
	local z = zoneKind[m]
	if z == nil then
		local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(m)
		z = info and info.mapType == 3 or false
		zoneKind[m] = z
	end
	return z
end

-- the pointer, as a place on the zone (0-1), when it is over that zone on its map
function F.pointAt(f)
	local api = F.api()
	if not (api and api.GetCursorMapPosition and f.zone) then return nil end
	local ok, m, x, y = pcall(api.GetCursorMapPosition)
	if not ok or not m then return nil end
	if m ~= f.zone and P.zoneOf(m) ~= f.zone then return nil end
	return x, y
end

local function hideShade()
	if sh then sh:Hide() end
	F.ok = false
end

-- lay the shade out for zone m (once per change), then place and size it over the zone each frame
function F.place(elapsed)
	F.wait = (F.wait or 0) + (elapsed or 0)
	local m = F.zone()
	if not m or not NR.opt("mapIcons") or P.peeking() then return hideShade() end
	F.anchor(m)
	local k, u1, v1 = F.view()
	-- the marks it read the view off moved on (its marks are reused as you pan): look again now,
	-- unless the last look found nothing either (then only every SCAN_EVERY)
	-- (a zone not learned yet waits its turn either way: our marks there may not be drawn yet)
	if (not k or not zoneAt[m]) and (F.wait >= F.SCAN_EVERY or (F.found and zoneAt[m])) then
		F.wait = 0
		F.found = F.scan()
		k, u1, v1 = F.view()
	end
	local z = zoneAt[m]
	if not (k and z) then return hideShade() end
	local wk = P.workOn(m)
	local list = wk and wk.shade
	if not (list and #list > 0) then return hideShade() end
	local zw, zh = z[2] * k, z[4] * k
	if zw <= 0 or zh <= 0 then return hideShade() end
	if dressedFor ~= m or dressedWork ~= wk then
		dressedFor, dressedWork = m, wk
		sh.zone = m
		P.shadeDress(sh, wk, F.BASE, F.BASE * zh / zw)
	end
	-- placed again only when the view or the zone moved: a new scale lays out every cell again
	local was = F.placed
	if not (was and was[1] == m and was[2] == k and was[3] == u1 and was[4] == v1 and was[5] == wk and sh:IsShown()) then
		F.placed = was or {}
		local p = F.placed
		p[1], p[2], p[3], p[4], p[5] = m, k, u1, v1, wk
		local sc = zw / F.BASE
		sh:SetScale(sc)
		sh:ClearAllPoints()
		sh:SetPoint("TOPLEFT", viewport, "TOPLEFT", (z[1] - u1) * k / sc, -(z[3] - v1) * k / sc)
		sh:SetSize(F.BASE, F.BASE * zh / zw)
		sh:Show()
		F.places = (F.places or 0) + 1
	end
	F.ok = true
end

-- once its view exists: our frame goes in it, just under its marks
function F.join()
	if over then return true end
	if not (F.api() and findLayer()) then return false end
	over = CreateFrame("Frame", nil, viewport)
	over:SetAllPoints(viewport)
	over:SetFrameLevel(math.max((viewport:GetFrameLevel() or 0) + 1, (layerHost:GetFrameLevel() or 2) - 2))
	if over.EnableMouse then over:EnableMouse(false) end
	sh = CreateFrame("Frame", nil, over)
	if sh.EnableMouse then sh:EnableMouse(false) end
	sh.pointAt = F.pointAt
	sh:Hide()
	over:SetScript("OnUpdate", function(_, elapsed) F.place(elapsed) end)
	over:SetScript("OnHide", function() F.ok = false end)
	return true
end

-- its marks are laid down a moment after its map opens: look again a few times
function F.tryJoin(left)
	if F.join() or left <= 0 or not (C_Timer and C_Timer.After) then return end
	local api = F.api()
	if not (api and api.IsShown()) then return end
	C_Timer.After(0.2, function() F.tryJoin(left - 1) end)
end

-- quests changed, the zone changed: lay the shade out again next frame
function F.forget() dressedFor, dressedWork = nil, nil end
local forgetWork = P.forgetWork
P.forgetWork = function(...)
	F.forget()
	return forgetWork(...)
end

-- true while the shade is drawn on Forever World Map: Blizzard's hidden map then lays down no
-- shade of its own for that map to copy (Pins.lua refresh)
function P.foreverDraws() return F.ok == true end

-- ---------------------------------------------------------------- quest marks and work dots
-- That map only had a copy
-- of our marks, taken off Blizzard's hidden map now and then (never in a fight or a dungeon),
-- so a step ticked or a quest taken with it open left it showing the old set. Now the marks
-- and dots are handed to it directly, through its public list, each time ours change and each
-- time it opens: the same marks the minimap shows, the same pictures, the same hover words.
F.MARKS = "EmberpathMarks"
F.NOW = 1.35                              -- the step you are on, this much bigger (no glow there)
F.DOT_MAX = 160                           -- work dots handed over for one zone
local handed = {}                         -- [key] = true while that map holds it
F.seen = {}
local live = {}                           -- [key] = { the mark or the dot's quest, who rides along }: read at hover time
local tried, took = 0, 0
-- one mark or dot: its sign is worked out first, and its spec and hover are only made when the
-- sign changed. The hover and the click read `live`, kept fresh on every call, so a mark that
-- stayed put never speaks of what it was before.
local keys = {}                           -- the names of the marks, made once ("m1411:3")
local function keyOf(kind, m, n)
	local t = keys[kind .. m]
	if not t then t = {} keys[kind .. m] = t end
	local k = t[n]
	if not k then k = kind .. m .. ":" .. n t[n] = k end
	return k
end
local function hand(api, seen, key, what, more, m, x, y, role, size, alpha, now)
	seen[key] = true
	local l = live[key]
	if not l then l = {} live[key] = l end
	l[1], l[2] = what, more
	-- the sign: where, which picture, how strong (plain fields, so a look that changes nothing makes nothing)
	if handed[key] and l.x == x and l.y == y and l.role == role and l.size == size and l.alpha == alpha then return end
	l.x, l.y, l.role, l.size, l.alpha = x, y, role, size, alpha
	local file, tc = P.iconOf(role)
	if not file then handed[key] = nil return end
	tried = tried + 1
	local spec = { uiMapID = m, x = x, y = y, icon = file, texCoord = tc, size = size, color = { 1, 1, 1, alpha } }
	if what.about then                    -- a dot: where a quest's work is
		spec.tooltip = function() local v = live[key] if v and v[1] then P.workTip(v[1].about) end end
	else
		spec.alwaysShow = now and true or nil
		spec.tooltip = function() local v = live[key] if v and v[1] then P.markTip(v[1], v[2]) end end
		spec.onClick = function() local v = live[key] if v and v[1] then P.go(v[1]) end end
	end
	local ok, done = pcall(api.AddPin, F.MARKS, key, spec)
	if ok and done then took = took + 1 handed[key] = true else handed[key] = nil end
end
function F.marksFor(api, seen, m)
	local size = P.SIZE.map.road * P.grow(false)
	local dotSize = P.SIZE.map.dot * P.grow(false)
	local share = P.MERGE_N
	local placed = P.marksFor(m, share)
	local wk = P.workOn(m)
	local n = 0
	for _, d in ipairs(P.dotsClear(wk and wk.dots, placed, share)) do
		if n >= F.DOT_MAX then break end
		n = n + 1
		local role = d.about.role or P.dotRole(d.about.tone)
		hand(api, seen, keyOf("d", m, n), d, nil, m, d.x / 100, d.y / 100, role, dotSize, 0.95)
	end
	for k, pl in ipairs(placed) do
		local e = pl.e
		if pl.x >= 0 and pl.x <= 1 and pl.y >= 0 and pl.y <= 1 then
			local role = P.roleOf(e) or ""
			local soft = e.extra == "pace" or e.kind == "give"
			hand(api, seen, keyOf("m", m, k), e, e.more, m, pl.x, pl.y, role, size * (e.now and F.NOW or 1), soft and 0.8 or 1, e.now)
		end
	end
end
function F.marks()
	local api = F.api()
	if not api then return end
	if tried > 0 and took == 0 then return end           -- it refused them all: the copy is all there is
	local open = api.IsShown()
	if not open and next(handed) == nil then return end
	local seen = F.seen
	for k in pairs(seen) do seen[k] = nil end
	if open and NR.opt("mapIcons") and not (P.peeking and P.peeking()) then
		local here = NR.travel and NR.travel.where()
		local shown = F.zone()
		if shown then F.marksFor(api, seen, shown) end
		if here and here ~= shown then F.marksFor(api, seen, here) end    -- looking at another zone: yours keeps its marks
	end
	for key in pairs(handed) do
		if not seen[key] then
			if api.RemovePin then pcall(api.RemovePin, F.MARKS, key) end
			handed[key] = nil
		end
	end
	for key in pairs(live) do if not seen[key] then live[key] = nil end end
	F.marked = 0
	for _ in pairs(handed) do F.marked = F.marked + 1 end
end
-- true while that map takes our marks directly (it has, at least once, or has not been asked
-- yet): Blizzard's hidden map then lays none down for it to copy. If it ever refuses them
-- all, the copy is all there is, and it stays.
function P.foreverMarks() return F.api() ~= nil and (tried == 0 or took > 0) end

-- its map is built the first time it opens: join then
NR.on("PLAYER_LOGIN", function()
	local api = F.api()
	if not api then return end
	if api.OnMapChanged then
		pcall(api.OnMapChanged, F.OWNER, function(_, shown)
			if shown then F.wait = F.SCAN_EVERY F.tryJoin(10) end
			F.marks()
		end)
	end
	F.anchor(NR.travel and NR.travel.where())
end)
NR.on("ZONE_CHANGED_NEW_AREA", function() F.anchor(NR.travel and NR.travel.where()) end)

-- for the tests
F.forTest = { zoneAt = zoneAt, refs = refs, reset = function()
	for k in pairs(anchored) do anchored[k] = nil end
	for k in pairs(zoneAt) do zoneAt[k] = nil end
	for k in pairs(refs) do refs[k] = nil end
	layerHost, viewport, over, sh, dressedFor, dressedWork = nil, nil, nil, nil, nil, nil
	F.ok, F.wait = false, 0
	for k in pairs(handed) do handed[k] = nil end
	for k in pairs(live) do live[k] = nil end
	tried, took = 0, 0
end, frames = function() return over, sh end }
