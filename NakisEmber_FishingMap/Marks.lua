-- Schools and floating wreckage on the game's own world map and minimap, so nobody has to open the journal to find them.
-- The journal's marks and the journal's words, all in one dark ink: a mark says where a place is, and
-- marks share a spot too often for a colour to say whose it is. What you caught is in the box.
--   * Two switches, mapSchools and mapWrecks, for both maps. This folder is loaded when one of them goes on.
--   * World map: pins of the map's own, close ones sharing a mark until you zoom in. Drawn when the map draws.
--   * Minimap: a look every two seconds at what is near. Only while something is near does a frame follow your steps,
--     and it places marks only when you moved. Away from water, or with both switches off, nothing runs.
local NR = _G.EmbertraceFishingHost
if not (NR and NR.fishing) then return end
local F, P = NR.fishing, NR.pins
local M = {}
F.map, F.mapLoaded = M, true

M.SIZE, M.MINI = 18, 14                 -- on the world map and the minimap, before their own size settings
M.APART = 1.75                          -- world map marks nearer than this share of their size are one mark
M.MOST = 10                             -- on the minimap at once
M.EVERY, M.STEP = 2, 0.2                -- seconds between looks; and between places on a client that won't follow you
M.CAST = 45                             -- yards: a long cast and a step (as Know.lua's FAR)
M.KEEP = 0.5                            -- one already on the minimap counts as this much nearer (squared)
M.LEVELS = { "PIN_FRAME_LEVEL_VIGNETTE", "PIN_FRAME_LEVEL_AREA_POI" }      -- under the quest marks
M.ART = "Interface\\AddOns\\NakisEmber_FishingMap\\Art\\fm-marks"
local CELL = { s = 0, r = 1 }           -- a school, a wreck

local floor, sqrt, max, min = math.floor, math.sqrt, math.max, math.min
local NONE = {}
local function now() return GetTime and GetTime() or 0 end
local function on(kind) return NR.opt(kind == "s" and "mapSchools" or "mapWrecks") and true or false end
local function either() return on("s") or on("r") end

-- ---------------------------------------------------------------- the places of a zone
local pools
local function poolOf(id)
	if not pools then
		pools = {}
		for l in M.POOLS:gmatch("[^\n]+") do
			local i, name, kind, a, b, back, till = strsplit("|", l)
			pools[tonumber(i)] = { name = name, kind = kind, a = tonumber(a), b = tonumber(b), back = tonumber(back), till = tonumber(till) }
		end
	end
	return pools[id]
end
local zones = {}              -- [map] = its places; forgotten when a switch moves or you caught something
local function yards(a, b) return sqrt((a.wx - b.wx) ^ 2 + (a.wy - b.wy) ^ 2) end
local function read(map)
	local out = {}
	local from = M.SPOTS:find("#" .. map .. "\n", 1, true)
	local world = NR.travel and NR.travel.world
	if not world then return out end
	local function add(x, y, who, s, r, met)
		local c, wx, wy = world(map, x, y)
		local e = { map = map, x = x, y = y, c = c, wx = wx, wy = wy, who = who, s = s, r = r, met = met, n = 0, last = 0 }
		out[#out + 1] = e
		return e
	end
	if from then
		from = M.SPOTS:find("\n", from, true) + 1
		local part = M.SPOTS:sub(from, (M.SPOTS:find("\n#", from, true) or #M.SPOTS + 1) - 1)
		for l in part:gmatch("[^\n]+") do
			local ids, at = l:match("^([%d,]+)|(.*)$")
			local who, s, r = {}, false, false
			for i in (ids or ""):gmatch("%d+") do
				local p = poolOf(tonumber(i))
				if p then who[#who + 1] = p if p.kind == "r" then r = true else s = true end end
			end
			for x, y, met in (at or ""):gmatch("(%d+),(%d+),(%a?)") do add(x / 10, y / 10, who, s, r, met == "b" and 2 or met == "a" and 1 or 0) end
		end
	end
	-- your own: a place you fished within a cast of a known one is that one. A school or wreck nobody wrote down is its own
	local known = #out
	for _, p in ipairs(F.spots(map)) do
		local c, wx, wy = world(map, p.x, p.y)
		local at, best, far = { wx = wx, wy = wy }, nil, nil
		for i = 1, wx and known or 0 do
			local e = out[i]
			if e.wx and e.c == c and (p.kind ~= "s" or e.s) and (p.kind ~= "r" or e.r) then
				local d = yards(at, e)
				if d <= M.CAST and (not far or d < far) then best, far = e, d end
			end
		end
		if not best and (p.kind == "s" or p.kind == "r") then best = add(p.x, p.y, NONE, p.kind == "s", p.kind == "r", 3) end
		if best then
			for _, it in ipairs(p.items) do best.n = best.n + (it[2] or 0) end
			best.last = max(best.last, p.last or 0)
		end
	end
	return out
end
-- Those the switches let through, each with the one mark it wears. Most places have a school one time and a wreck the
-- next: with both switched on they wear the one their neighbour does not, so a coast shows both (as in the journal).
function M.places(map)
	if not map then return NONE end
	local z = zones[map]
	if z then return z end
	z = {}
	local s, r = on("s"), on("r")
	for _, e in ipairs(read(map)) do
		if e.s and s or e.r and r then z[#z + 1] = e end
	end
	table.sort(z, function(a, b)            -- those somebody met first, then as the map reads
		if a.met ~= b.met then return a.met > b.met end
		if a.x ~= b.x then return a.x < b.x end
		return a.y < b.y
	end)
	for i, e in ipairs(z) do
		if e.s and s and e.r and r then
			local best, far
			for k = 1, i - 1 do
				local d = (z[k].x - e.x) ^ 2 + (z[k].y - e.y) ^ 2
				if not far or d < far then best, far = z[k], d end
			end
			e.mark = best and best.mark == "r" and "s" or "r"
		else e.mark = e.s and s and "s" or "r" end
	end
	zones[map] = z
	return z
end
local function forget() for k in pairs(zones) do zones[k] = nil end end

-- ---------------------------------------------------------------- the box under the pointer
local MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }
local clock = date or os and os.date
local function when(t) return ("%s %d"):format(MONTHS[tonumber(clock("%m", t))] or "", tonumber(clock("%d", t)) or 0) end
local function range(a, b) return a == b and tostring(a) or ("%d to %d"):format(a, b) end
local function minutes(a, b) return range(max(1, floor(a / 60 + 0.5)), max(1, floor(b / 60 + 0.5))) .. " min" end
local trip, tripOf
local function leading(e) return trip ~= nil and NR.arrow and NR.arrow.trip == trip and tripOf == e.map .. ":" .. e.x .. ":" .. e.y end
local function named(e) return e.who[1] and e.who[1].name or e.mark == "r" and "A wreck" or "A school" end
local function lines(b, f)
	local e, more = f.e, f.more or NONE
	if not e then return end
	local names, first, n = {}, {}, 0
	local caught, last = 0, 0
	local function take(o)
		caught, last = caught + o.n, max(last, o.last)
		for _, p in ipairs(o.who) do
			local h = first[p.name]
			if not h then n = n + 1 names[n] = p.name first[p.name] = { p.a, p.b, p.back, p.till }
			else h[1], h[2], h[3], h[4] = min(h[1], p.a), max(h[2], p.b), min(h[3], p.back), max(h[4], p.till) end
		end
	end
	take(e)
	for _, o in ipairs(more) do take(o) end
	b.title(n > 1 and "Schools and wrecks" or names[1] or named(e))
	if #more > 0 then b.line(("%d places close together"):format(#more + 1), "quiet") end
	if caught > 0 then b.line(("%s caught here, last on %s"):format(NR.big and NR.big(caught) or caught, when(last)), "good") end
	if n == 1 then
		local h = first[names[1]]
		b.pair("Holds", range(h[1], h[2]))
		b.pair("Fished out, it is back after", minutes(h[3], h[4]))
	else
		table.sort(names)
		for _, name in ipairs(names) do b.pair(name, "back after " .. minutes(first[name][3], first[name][4])) end
	end
	if not f.small then b.does("Click", leading(e) and "Stop leading" or "Take me there") end
end
local function enter(f) if f.e then NR.tips.box(f, lines, "ANCHOR_RIGHT") end end
local function leave(f) NR.tips.hide(f) end
function M.go(e)
	local A = NR.arrow
	if not (e and A and A.detour) then return end
	if leading(e) then A.detour(nil) trip = nil return end
	A.detour({ e.map, e.x, e.y }, named(e))
	trip, tripOf = A.trip, e.map .. ":" .. e.x .. ":" .. e.y
end
local function dress(f, e, more, small)
	f.e, f.more, f.small = e, more, small
	local c = CELL[e.mark]
	f.tex:SetTexture(M.ART)
	f.tex:SetTexCoord(c / 2, (c + 1) / 2, 0, 1)
	local size = small and M.MINI * P.grow(true) or M.SIZE * P.grow(false)
	f:SetSize(size, size)
end

-- ---------------------------------------------------------------- the world map
EmbertraceFishPinMixin = {}
local Pin = EmbertraceFishPinMixin
function Pin:OnLoad()
	if not rawget(self, "tex") then
		self.tex = self:CreateTexture(nil, "ARTWORK")
		self.tex:SetAllPoints()
	end
	if self.SetScalingLimits then self:SetScalingLimits(1, 1, 1) end      -- one size on screen at every zoom
	self:EnableMouse(true)
end
function Pin:OnMouseEnter() enter(self) end
function Pin:OnMouseLeave() leave(self) end
local clicked = -1
Pin.OnMouseUp = NR.timed(function(self, button, inside)
	if inside == false then return end         -- dragged off it: no click
	if not ((button == nil or button == "LeftButton") and self.e) then return end
	if now() == clicked then return end        -- one click, however many ways the map passes it on
	clicked = now()
	M.go(self.e)
	enter(self)
end, "fishing marks")
Pin.OnMouseClickAction = Pin.OnMouseUp
local level
function Pin:OnAcquired(e, more)
	if not rawget(self, "tex") then self:OnLoad() end
	dress(self, e, more, false)
	if level == nil then
		level = false
		local mgr = self:GetMap().GetPinFrameLevelsManager and self:GetMap():GetPinFrameLevelsManager()
		for _, name in ipairs(M.LEVELS) do
			local ok, l = pcall(function() return mgr:GetValidFrameLevel(name) end)
			if ok and type(l) == "number" then level = name break end
		end
	end
	if level and self.UseFrameLevelType then self:UseFrameLevelType(level) end
	self:SetPosition(e.x / 100, e.y / 100)
end

M.TEMPLATE = "EmbertraceFishPinTemplate"
local provider, drawnAt
-- How wide the map is drawn now, zoom and all, on screen
local function wide(map)
	local sc = map and rawget(map, "ScrollContainer")
	local ok, w = pcall(function() return max(sc:GetWidth(), sc.Child:GetWidth() * sc:GetCanvasScale()) end)
	return ok and type(w) == "number" and w > 1 and w or 1000
end
-- Does MapUtils let this kind through just now (its eye hides all map icons at once)? Always yes without it.
local BOX = { s = "school", r = "wreck" }
local function let(kind, map)
	local link = NR.mapLink
	return not (link and link.joined) or link.shown(BOX[kind], map)
end
-- The places of map `shown`, those that would lie on each other as one. -> { { e, more } }
function M.group(shown, w)
	local gap, tall = M.SIZE * P.grow(false) * M.APART / w * 100, 2 / 3      -- in hundredths of the map's width; maps are 3 to 2
	local out, r = {}, gap * gap
	for _, e in ipairs(M.places(shown)) do
		local host
		for _, g in ipairs(out) do
			if (g[1].x - e.x) ^ 2 + ((g[1].y - e.y) * tall) ^ 2 < r then host = g break end
		end
		if host then host[2] = host[2] or {} host[2][#host[2] + 1] = e
		else out[#out + 1] = { e } end
	end
	return out
end
local function draw(self)
	local map = self:GetMap()
	map:RemoveAllPinsByTemplate(M.TEMPLATE)
	local shown = map:GetMapID()
	if not (shown and either()) or P.peeking() then return end
	drawnAt = wide(map)
	local s, r = let("s", shown), let("r", shown)
	for _, g in ipairs(M.group(shown, drawnAt)) do
		if g[1].mark == "s" and s or g[1].mark == "r" and r then map:AcquirePin(M.TEMPLATE, g[1], g[2]) end
	end
end
local function join()
	local W = rawget(_G, "WorldMapFrame")
	if provider or not (W and W.AddDataProvider and W.AcquirePin and MapCanvasDataProviderMixin and MapCanvasPinMixin and CreateFromMixins and Mixin) then return end
	local mine = {}
	for k, v in pairs(Pin) do mine[k] = v end
	Mixin(Pin, MapCanvasPinMixin, mine)
	-- (as our quest marks: in a fight the game stops an addon's pin from setting its mouse up. Pins.lua, P.joinMap)
	for _, name in ipairs({ "SetPassThroughButtons", "SetPropagateMouseClicks" }) do
		Pin[name] = function(self, ...)
			if InCombatLockdown and InCombatLockdown() then return end
			local mt = getmetatable(self)
			local real = mt and type(mt.__index) == "table" and mt.__index[name]
			if real then return real(self, ...) end
		end
	end
	provider = CreateFromMixins(MapCanvasDataProviderMixin)
	provider.RefreshAllData = NR.timed(draw, "fishing marks")
	function provider:OnCanvasScaleChanged()      -- zoomed by a fifth or more: which places share a mark has changed
		if not either() then return end
		local w = wide(self:GetMap())
		if not drawnAt or math.abs(w - drawnAt) > drawnAt * 0.2 then self:RefreshAllData() end
	end
	function provider:RemoveAllData() self:GetMap():RemoveAllPinsByTemplate(M.TEMPLATE) end
	W:AddDataProvider(provider)
end
local function redraw()
	local W = rawget(_G, "WorldMapFrame")
	if provider and W and W:IsShown() then provider:RefreshAllData() end
end
M.redraw = redraw

-- ---------------------------------------------------------------- the minimap
local pool, near, shares, kept = {}, {}, {}, setmetatable({}, { __mode = "k" })
local still, spot = {}, {}              -- where the marks were last placed from; what the look knows of where you are
local ticking, looks = false, 0
local follow = CreateFrame("Frame")
follow:Hide()
M.follow, M.near, M.pool = follow, near, pool
local function hide()
	for i = #near, 1, -1 do near[i] = nil end
	for _, f in ipairs(pool) do f:Hide() end
	still.x = nil
	follow:Hide()
end
local function turned()                 -- how far the minimap is turned: 0 unless it turns with you
	local get = C_CVar and C_CVar.GetCVar or GetCVar
	return get and get("rotateMinimap") == "1" and GetPlayerFacing and GetPlayerFacing() or 0
end
local function place(wx, wy)
	local r, turn = NR.minimapRadius(), turned()
	if still.x == wx and still.y == wy and still.r == r and still.t == turn then return end
	still.x, still.y, still.r, still.t = wx, wy, r, turn
	M.placed = (M.placed or 0) + 1
	local half = (Minimap:GetWidth() or 140) / 2
	local k = half / r
	local c, s = 1, 0
	if turn ~= 0 then c, s = math.cos(-turn), math.sin(-turn) end
	for i, e in ipairs(near) do
		local f = pool[i]
		local x, y = -(e.wy - wy) * k, (e.wx - wx) * k
		x, y = x * c - y * s, x * s + y * c
		if P.fit(x, y, half - M.MINI / 4) then
			f:SetPoint("CENTER", Minimap, "CENTER", x, y)
			if not f:IsShown() then f:Show() end
		elseif f:IsShown() then f:Hide() end
	end
end
local function mark(i)
	local f = pool[i]
	if f then return f end
	f = CreateFrame("Frame", nil, Minimap)
	f:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 3)            -- over the map, under our quest dots and marks
	f.tex = f:CreateTexture(nil, "ARTWORK")
	f.tex:SetAllPoints()
	f:EnableMouse(true)
	if f.SetMouseClickEnabled then f:SetMouseClickEnabled(false) end      -- a click still pings the map under it
	f:SetScript("OnEnter", enter)
	f:SetScript("OnLeave", leave)
	f:Hide()
	pool[i] = f
	return f
end
local pick = {}
local function nearer(a, b) return a.d < b.d end
local function look()
	looks = looks + 1
	M.looks = looks
	if not (Minimap and Minimap:IsVisible()) then return hide() end
	local map, mx, my = NR.travel.where()
	local c, wx, wy
	if map then c, wx, wy = NR.travel.world(map, mx, my) end
	local r = NR.minimapRadius()
	if not (wx and r and r > 0) then return hide() end      -- (a dungeon gives no place)
	local a, b, _, inst
	if UnitPosition then a, b, _, inst = UnitPosition("player") end
	spot.follow = a and b and math.abs(a - wx) + math.abs(b - wy) <= P.TRUST_YARDS and true or false
	spot.inst = inst
	if spot.follow then wx, wy = a, b end
	local reach = (r * 1.4) ^ 2
	for i = #pick, 1, -1 do pick[i] = nil end
	local zone = P.zoneOf(map)
	local s, w = let("s", zone), let("r", zone)
	for _, e in ipairs(M.places(zone)) do
		if e.c == c and e.wx and (e.mark == "s" and s or e.mark == "r" and w) then
			local d = (e.wx - wx) ^ 2 + (e.wy - wy) ^ 2
			if d <= reach then e.d = kept[e] and d * M.KEEP or d pick[#pick + 1] = e end
		end
	end
	if #pick == 0 then return hide() end
	table.sort(pick, nearer)
	for k in pairs(kept) do kept[k] = nil end
	-- those that would lie on each other share a mark, as on the world map
	local gap = (M.MINI * P.grow(true) * 1.15 * r / ((Minimap:GetWidth() or 140) / 2)) ^ 2
	local n = 0
	for _, e in ipairs(pick) do
		local host
		for i = 1, n do
			if (near[i].wx - e.wx) ^ 2 + (near[i].wy - e.wy) ^ 2 < gap then host = i break end
		end
		if host then local m = shares[host] or {} shares[host] = m m[#m + 1] = e
		elseif n < M.MOST then
			n = n + 1
			near[n], shares[n], kept[e] = e, nil, true
		end
	end
	for i = #near, n + 1, -1 do near[i] = nil end
	for i = 1, n do dress(mark(i), near[i], shares[i], true) shares[i] = nil end
	for i = n + 1, #pool do pool[i]:Hide() end
	still.x = nil
	place(wx, wy)
	follow:SetShown(spot.follow)
end
M.look = look
follow:SetScript("OnUpdate", NR.timed(function()
	local a, b, _, inst = UnitPosition("player")
	if a and inst == spot.inst then place(a, b) end
end, "fishing marks"))
local tick
tick = NR.timed(function()
	if not either() then ticking = false return hide() end
	look()
	-- on a client that keeps your place another way, the marks move on this timer alone
	C_Timer.After(#near > 0 and not spot.follow and M.STEP or M.EVERY, tick)
end, "fishing marks")

-- ---------------------------------------------------------------- switched on, off, or something changed
function M.apply()
	forget()
	join()
	redraw()
	if not either() then return hide() end
	if ticking then look() return end
	ticking = true
	tick()
end
F.listen(function(what) if what == "catch" and either() then forget() redraw() end end)
NR.on("MODIFIER_STATE_CHANGED", function(key) if (key == "LALT" or key == "RALT") and either() then redraw() end end)
