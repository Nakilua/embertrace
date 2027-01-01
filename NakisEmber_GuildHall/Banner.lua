-- Banner.lua: the guild's own tabard, as the game shows it: its cloth, its trim and its emblem, with our folds and light on top.
-- Which guild it is comes only from the game; the pictures of the emblems stay the game's. No design, or no word of one yet: plain wool.
--   P.banner.info() -> { cloth, trim, ink = { r, g, b }, border = 0 to 5, emblem = file or nil, style = 0 to 195 or nil }
--   P.banner.hang(parent, "big" | "small" | "pennant", x, y) -> b, placed in the scene.   b:colour() b:shown(on) b:moment(t), t = 0 to 16
--   P.banner.small(texture) -> true: puts the small emblem on it; false: this guild has none
--   P.banner.follow(owner, fn)      fn when the guild has a new tabard
--   and the wax (P.seal) and the stamp (P.stamp)
local NR = _G.EmbertraceGuildHost
if not NR or not NR.guild or not NR.guild.hall then return end
local U, K, D = NR.guild, NR.kit, NR.dusk
local P = U.hall
local C, T = P.C, {}
P.banner = T
local min, max, floor = math.min, math.max, math.floor
local function clamp(v) return min(1, max(0, v)) end

-- ---------------------------------------------------------------- what the game says
local PLAIN = { cloth = { 0.42, 0.40, 0.37 }, trim = { 0.62, 0.60, 0.56 }, ink = { 0.5, 0.5, 0.5 }, border = 0 }
local function number(v) return type(v) == "number" and not U.dark(v) and v or nil end
local function rgb(c)
	if type(c) ~= "table" then return nil end
	local ok, r, g, b = pcall(function() return c:GetRGB() end)
	if not ok then r, g, b = c.r, c.g, c.b end
	r, g, b = number(r), number(g), number(b)
	return r and g and b and { clamp(r), clamp(g), clamp(b) } or nil
end
local function trimStyle()           -- 0 ribbon, 1 feathers, 2 leaves, 3 bricks, 4 cut-outs, 5 bones: the game tells it only by the file it would draw
	local ok, _, _, _, _, upper = pcall(GetGuildTabardFiles or error)
	upper = ok and number(upper)
	return upper and upper >= 180163 and upper <= 180365 and floor((upper - 180163) / 34) or 0
end
local info, mark = PLAIN, ""
local followers = setmetatable({}, { __mode = "k" })
function T.info() return info end
function T.follow(owner, fn) followers[owner] = fn end
function T.read()                    -- asks again; tells everybody who follows when it is another one
	local ok, t = pcall(C_GuildInfo and C_GuildInfo.GetGuildTabardInfo or error, "player")
	if not ok then ok, t = pcall(C_GuildInfo and C_GuildInfo.GetGuildTabardInfo or error) end
	local new = PLAIN
	if ok and type(t) == "table" then
		local cloth, style = rgb(t.backgroundColor), number(t.emblemStyle)
		local emblem = number(t.emblemFileID)
		if cloth and emblem and emblem > 0 then
			new = { cloth = cloth, trim = rgb(t.borderColor) or cloth, ink = rgb(t.emblemColor) or PLAIN.ink, border = trimStyle(), emblem = emblem, style = style and style >= 0 and style < 256 and floor(style) or nil }
		end
	end
	local m = table.concat({ new.border, new.emblem or 0, new.style or -1, new.cloth[1], new.cloth[2], new.cloth[3], new.trim[1], new.trim[2], new.trim[3], new.ink[1], new.ink[2], new.ink[3] }, " ")
	if m == mark then return false end
	info, mark = new, m
	for _, fn in pairs(followers) do fn() end
	return true
end
local function again() if NR.book.isOpen("guild") then T.read() end end
NR.on("GUILDTABARD_UPDATE", again)
NR.on("PLAYER_GUILD_UPDATE", again)
local SHEET = 459023                 -- the game's small emblems, sixteen across and sixteen down
function T.small(t)
	local n = info.style
	if not n then return false end
	local c, l = n % 16, floor(n / 16)
	P.pic(t, SHEET)
	t:SetTexCoord(c / 16, (c + 1) / 16, l / 16, (l + 1) / 16)
	return true
end

-- ---------------------------------------------------------------- how a colour looks on wool in this hall
-- The game can only darken a picture, so the richness is put in here: a warm light over everything, and crimson leans to
-- scarlet instead of pink. Measured against the painted banners, by night and by day.
local NIGHT = { { 0.990, 0.067, -0.006, 0.068, 0.195 }, { 0.072, 0.778, 0.080, 0.016, -0.248 }, { 0.082, 0.089, 0.756, -0.037, -0.778 } }
local DAY = { { 0.989, 0.019, -0.045, 0.295, 0.111 }, { 0.000, 0.866, 0.092, 0.238, -0.068 }, { 0.021, 0.012, 0.931, 0.170, -0.773 } }
local function wool(c, day, thread)
	local m, r, g, b = day and DAY or NIGHT, c[1], c[2], c[3]
	local lean = clamp((0.56 - b / max(r, 0.01)) / 0.2) * clamp((r - g * 1.6) / 0.3) * b
	local o = {}
	for i = 1, 3 do local k = m[i] o[i] = clamp(k[1] * r + k[2] * g + k[3] * b + k[4] + k[5] * lean) end
	if thread then          -- gold thread shines yellower than gold wool, and white thread stays white
		local gold = clamp((r - b) / 0.35) * clamp((g / max(r, 0.01) - 0.5) / 0.2) * r
		local pale = min(r, g, b)
		o[1], o[2], o[3] = o[1] * (1 - 0.06 * pale), clamp(o[2] + (day and thread - 0.10 or thread) * gold + 0.04 * pale), clamp(o[3] + (day and 0.02 or 0.09) * gold + 0.07 * pale)
		if day then o[3] = max(o[3], (thread > 0 and 0.48 or 0.58) * gold) end
		if day and thread > 0 and gold > 0 then      -- an emblem's gold never leans greener than the guild chose it, or it turns lime beside the brass
			local k = min(1, gold * 1.6)
			o[2] = min(o[2], o[2] * (1 - k) + (o[3] + (o[1] - o[3]) * (g - b) / (r - b)) * k)
		end
	end
	return o[1], o[2], o[3]
end
local function lift(to, r, g, b)     -- a very dark trim is lifted to weathered stone, or its carving would drown
	local k = clamp(1 - (0.3 * r + 0.59 * g + 0.11 * b) / to)
	return clamp(r + k * to), clamp(g + k * to * 0.95), clamp(b + k * to * 0.84)
end
-- how wide each of the 196 emblems is, a letter each: the wide ones are drawn smaller, or they run into the trim
local WIDE = "DJLFLLHLTNNJFDJGKNMPJJCFFFHLIHJLHHL>JHB4KHIAHHJHF?FFH>E:F@L@HHLFHF6FHJFFJ@JH8FFF88HFJ<D@HBD@F8:DFDHF@JMHFHF2L@FHFFF8F@@BHHDD6:BDJFF<E@JDJ0FHFBJ>FDD:@H@D8DFHFFDHD=DBCDHJHF@BC??@B:IH<F?D<:<<=>5;?=@A"

-- ---------------------------------------------------------------- one banner
local KIND = { big = { 154, 284, 1 }, small = { 154, 284, 0.827, mirror = true }, pennant = { 40, 60, 1, dx = -5, dy = -9 } }      -- w, h, scale; a pennant's cloth is 30 x 45, its rod reaches past it
function T.hang(parent, kind, x, y)
	local V, b = KIND[kind], { on = true, at = 0 }
	local small, k, h = kind == "pennant", V[3], V[2] * V[3]
	local function pic(name, sub)
		local t = parent:CreateTexture(nil, "BORDER", nil, sub)
		if name then P.pic(t, name) P.scene.at(t, x + (V.dx or 0), y + (V.dy or 0), V[1] * k, h) end
		if V.mirror then t:SetTexCoord(1, 0, 0, 1) end
		if not small and t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) t:SetTexelSnappingBias(0) end      -- (or it ticks as it sways)
		return t
	end
	local cloth, trim = pic(small and P.ART .. "pennant" or P.ART .. "cloth", 0), pic(small and P.ART .. "pennant-trim" or nil, 1)
	if not small then P.scene.at(trim, x, y, V[1] * k, h) end
	local folds, crest, top, tall = { pic(small and P.ART .. "pennant-folds" or P.ART .. "folds", 4), not small and pic(P.ART .. "folds", 5) or nil }, {}, {}, 1
	for i = 1, small and 2 or 4 do crest[i] = pic(nil, i <= (small and 1 or 2) and 2 or 3) end
	local function place()              -- the emblem: the game's file is its right half, the left one is that seen in a mirror
		if small then
			for i, t in ipairs(crest) do local off = i == 1 and 0.6 or 0 P.scene.at(t, x + 0.5 - off, y + 8.5 + off, 29, 29) end
			return
		end
		local e = info.style and WIDE:byte(info.style + 1)
		tall = (e and min(164, 90 * 1024 / (14.2 * (e - 28))) or 152) * k
		local cx, cy = x + (V.mirror and 154 - 75.8 or 75.8) * k, y + 139 * k
		for i, t in ipairs(crest) do
			local ox, oy = 0, 0
			if i <= 2 then ox, oy = (V.mirror and 0.9 or -0.9) * k, k end      -- its shade, away from the lantern
			top[i] = cy + oy - tall * 0.527 - y
			P.scene.at(t, cx + ox - (i % 2 == 0 and tall / 2 or 0), y + top[i], tall / 2, tall)
		end
	end
	local function has() return small and info.style or not small and info.emblem end
	function b:shown(on)
		self.on = on
		for _, t in ipairs({ cloth, trim, folds[1], folds[2] }) do t:SetShown(on) end
		for _, t in ipairs(crest) do t:SetShown(on and has() and true or false) end
	end
	function b:colour()
		local day = P.day
		cloth:SetVertexColor(wool(info.cloth, day))
		if not small then P.pic(trim, P.ART .. "trim-" .. info.border) end
		trim:SetVertexColor(lift(day and 0.38 or 0.33, wool(info.trim, day, 0)))
		local r, g, bl = lift(0.16, wool(info.ink, day, 0.07))
		if small then r, g, bl = clamp(r * 1.12), clamp(g * 1.15), clamp(bl * 1.12) end      -- (so small, it needs a little more light)
		for i, t in ipairs(crest) do
			if small then T.small(t)
			elseif info.emblem then P.pic(t, info.emblem) if i % 2 == 1 then t:SetTexCoord(0, 1, 0, 1) else t:SetTexCoord(1, 0, 0, 1) end end
			if i <= #crest / 2 then t:SetVertexColor(0, 0, 0, 0.5) else t:SetVertexColor(r, g, bl) end
		end
		place()
		self:shown(self.on)
		self:moment(self.at)
	end
	-- Sixteen moments of the folds, the next one coming in over the last (the old goes a little slower, or every fold would pale
	-- half way), and the whole cloth swings a hair from its rod: every layer by the same slant, so nothing slides on anything.
	local shows, swung = -1, { cloth, trim, folds[1], folds[2] }      -- (made once: this runs twenty times a second)
	local function lean(t, foot, from, long)
		if not t.SetVertexOffset then return end
		local a, z = foot * from / h, foot * (from + long) / h
		t:SetVertexOffset(1, a, 0) t:SetVertexOffset(3, a, 0) t:SetVertexOffset(2, z, 0) t:SetVertexOffset(4, z, 0)
	end
	function b:moment(t)
		self.at = t
		if small or not self.on then return end
		local i, f, dim = floor(t) % 16, t % 1, P.day and 0.8 or 1
		if shows ~= i then
			shows = i
			for n, tex in ipairs(folds) do
				local m = (i + n - 1) % 16
				local l, r, u = m % 8 / 8 + 0.5 / 1024, (m % 8 + 1) / 8 - 0.5 / 1024, floor(m / 8) / 2
				if V.mirror then l, r = r, l end
				tex:SetTexCoord(l, r, u + 0.5 / 512, u + 0.5 - 0.5 / 512)
			end
		end
		folds[1]:SetAlpha(dim * (1 - f) / (1 - 0.45 * dim * f)) folds[2]:SetAlpha(dim * f)
		local a = t * math.pi / 8
		local foot = (1.5 * math.sin(a) + 0.35 * math.sin(2 * a)) * k * (V.mirror and -1 or 1) * P.scene.k
		for _, piece in ipairs(swung) do lean(piece, foot, 0, h) end
		if info.emblem then for n, piece in ipairs(crest) do lean(piece, foot, top[n], tall) end end
	end
	T.follow(b, function() b:colour() end)
	b:colour()
	return b
end

-- ---------------------------------------------------------------- wax, and a stamp set down a little crooked
function P.seal(parent, size)
	local s = CreateFrame("Frame", nil, parent)
	s:SetSize(size, size)
	P.pic(s:CreateTexture(nil, "ARTWORK", nil, 1), P.ART .. "seal"):SetAllPoints()
	local e, px = size * 0.5, max(0.7, size / 90)
	local deep, lit = s:CreateTexture(nil, "ARTWORK", nil, 2), s:CreateTexture(nil, "ARTWORK", nil, 3)
	deep:SetSize(e, e) deep:SetPoint("CENTER", -size * 0.025, size * 0.035)
	lit:SetSize(e, e) lit:SetPoint("CENTER", deep, "CENTER", px, -px)
	function s:look()
		local on = T.small(lit)
		if on then T.small(deep) lit:SetVertexColor(1, 0.6, 0.45, 0.6) deep:SetVertexColor(0.21, 0.02, 0.01, 0.9) end
		deep:SetShown(on and true or false) lit:SetShown(on and true or false)
	end
	T.follow(s, function() s:look() end)
	s:look()
	return s
end
function P.stamp(parent, size)
	local s, A = CreateFrame("Frame", nil, parent), math.rad(9)
	size = size or 25
	s.t = P.word(s, "paper-sc", size, "stamp", "CENTER")
	s.t:SetPoint("CENTER")
	if s.t.SetRotation then pcall(s.t.SetRotation, s.t, A) end
	local w, h, rim = 0, floor(size * 1.5 + 0.5), {}
	for i = 1, 3 do
		rim[i] = s:CreateTexture(nil, "ARTWORK")
		rim[i]:SetTexture(D.ART .. "btnline")
		rim[i]:SetTexCoord(i == 1 and 0 or i == 2 and 30 / 64 or 34 / 64, i == 1 and 30 / 64 or i == 2 and 34 / 64 or 1, 0, 1)
		K.paint(rim[i], C.stamp)
	end
	local function pose(k)
		local e, W, H = h * 0.47 * k, w * k, h * k
		for i, t in ipairs(rim) do
			local x, own = (i - 2) * (W - e) / 2, i == 2 and W - 2 * e or e
			t:SetSize(own, H) t:SetPoint("CENTER", x, 0)
			P.turn(t, A, x, 0, own, H)
		end
		s:SetAlpha(1.9 - 0.9 * k)
	end
	function s:set(words, new)
		self.t:SetText(words or "Paid")
		w = P.snap(P.wide(self.t) + size, self)
		self:SetSize(w, h)
		if new and P.moving() then P.run(self, 0.17, function(k) pose(1 + 0.55 * (1 - k) * (1 - k)) end, function() P.sound("stamp") end)
		else pose(1) if new then P.sound("stamp") end end
		return w, h
	end
	s:set("Paid")
	return s
end

