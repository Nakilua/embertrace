-- Embertrace Pages (loaded on demand): the Rewards page.
--   Your fire   the fire itself, alive, burning at night in the zone you are in; the days that feed it, the
--               three small things, and what you have to spend
--   Looks       a fitting room: your own card, arrow and name, wearing whichever look you point at
--   Stamps      Stamps.lua
-- What is earned, kept and worn is Embers.lua's; this only draws it. Looks only, and nothing runs while the
-- page is shut. The game itself moves the fire (a leafed picture, fades and drifts): no script does.

local NR = _G.EmbertracePagesHost
if not NR or not NR.embers then return end
local K, D, E, Book, P = NR.kit, NR.dusk, NR.embers, NR.book, NR.polish
local R = { tiles = {}, looks = {}, days = {} }
NR.rewards = R

local L = 24                                      -- words start and end this far in, level with the title and the close cross
local ONE, BLACK, EMBER = { 1, 1, 1 }, { 0, 0, 0 }, { 1, 0.48, 0.14 }
local FIRE = EMBER                                -- the colour your fire burns in (paintScene): its own, or a worn fire's
local CREAM, GOLD = { 1, 0.95, 0.89 }, { 1, 0.81, 0.6 }           -- what is written on a picture, whatever the theme
local pageW, pageH = 892, 640
local VIEWS = { { "fire", "Your fire", "Earned just by playing. Never bought, never lost." },
	{ "looks", "Looks", "Point at a look to try it on. Click to choose it." },
	{ "stamps", "Stamps", "A stamp for every zone you set foot in. Yours to keep." } }
local drawFire, drawLooks

local function moving() return NR.opt("motion") and not NR.opt("quiet") end
-- a font's own size on this page: the kit sets every text back to its role's when the look changes
local function sized(fs, size, role)
	if rawget(fs, "askSize") ~= size then K.setFont(fs, K.typeOf(role or rawget(fs, "role"), NR.skin())[1], size) end
end
-- the largest of these sizes that keeps the words on their line
local function fit(fs, width, ...)
	for i = 1, select("#", ...) do
		sized(fs, (select(i, ...)))
		if (fs:GetStringWidth() or 0) <= width then return end
	end
end
local function here()
	return C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
end

-- A tile: a breath of the theme's light and a fine line round it. t:dress(skin, "on" | "worn" | "hot" | nil)
local function tile(b)
	b.ground = K.glassPiece(b, "gt", "tile", 16, 11, "BACKGROUND", 0)
	b.rim = K.glassPiece(b, "gr", "tilerim", 16, 11, "BORDER", 1)
	function b:dress(skin, how)
		local a, l = skin.accent, skin.line
		local v = skin.light and 1.6 or 1
		if how == "on" then self.ground:set(nil, a[1], a[2], a[3], 0.15) self.rim:set(nil, a[1], a[2], a[3], 1)
		elseif how == "worn" then self.ground:set(nil, l[1], l[2], l[3], 0.05 * v) self.rim:set(nil, a[1], a[2], a[3], 0.5)
		elseif how == "warm" then self.ground:set(nil, a[1], a[2], a[3], 0.09) self.rim:set(nil, a[1], a[2], a[3], 0.36)
		else self.ground:set(nil, l[1], l[2], l[3], (how == "hot" and 0.09 or 0.05) * v) self.rim:set(nil, l[1], l[2], l[3], (how == "hot" and 0.3 or 0.12) * v) end
	end
	return b
end
R.tile, R.moving, R.sized = tile, moving, sized          -- (the Professions page is made of the same)

-- ---------------------------------------------------------------- your fire
-- The painting the fire is cut from (tools/make_blaze.py): the coal without its flame, and the flame alone in
-- 64 pictures. Measured in that painting's own points: where each lies, and the point that stands on the ground.
local COAL, FLAME = { 70, 488, 340 }, { 172, 269, 176, 352 }
local FOOT, WICK = { 240, 744 }, { 263, 621 }
local HEAT = { [0] = 0, 0.26, 0.36, 0.52, 0.64, 0.76, 0.88, 1 }        -- how much light each day's fire throws
local GROW = { 0, 0, 0.44, 0.56, 0.7, 0.85, 1 }                        -- and how tall its flame stands (no flame yet on the first two)
local SPECKS = { { -88, 4, 3.4, 0.95 }, { -81, 8, 1.8, 0.6 }, { -52, 6, 1.5, 0.5 }, { -23, 12, 2.6, 0.8 }, { -17, 9, 1.4, 0.55 }, { 57, 9, 1.7, 0.6 },
	{ 63, 12, 3, 0.9 }, { 101, 1, 2, 0.7 }, { 118, 6, 1.4, 0.4 }, { -117, -1, 1.5, 0.45 } }
local LINE = {
	[0] = "Finish a quest or beat an enemy, and it lights up.",
	"One day played. Your fire grows a little each day you play.",
	"Two days played. It blazes on the seventh.",
	"Three days played. It blazes on the seventh.",
	"Four days played. It blazes on the seventh.",
	"Five days played. It blazes on the seventh.",
	"Six days played. One more and it blazes.",
}
local ICON = { quests = "scroll", steps = "steps", places = "pin", skill = "hammer" }

local function buildScene(page)
	local s = { all = {}, sparks = {}, specks = {}, breaths = {} }
	page.scene = s
	local function pic(sub, tex, add)
		local t = page:CreateTexture(nil, "BACKGROUND", nil, sub)
		if tex then t:SetTexture(tex) end
		if add then t:SetBlendMode("ADD") end
		s.all[#s.all + 1] = t
		return t
	end
	local glow, lamp = D.ART .. "glow", D.ART .. "lamp"
	s.pic = pic(-8)                                   -- the zone, as it lies at night
	D.round(page, s.pic, Book.RADIUS, "top")
	s.warm = pic(-7, nil, true)                       -- and the same picture once more, only where the fire lights it
	local m = page.CreateMaskTexture and s.warm.AddMaskTexture and page:CreateMaskTexture(nil, "ARTWORK")
	if m then
		m:SetTexture(D.ART .. "melt-round", "CLAMP", "CLAMP")
		if pcall(s.warm.AddMaskTexture, s.warm, m) then s.mask = m end
	end
	s.side = pic(-6, D.ART .. "side")                 -- the page's own dark where the words stand
	s.top, s.foot = pic(-5, K.WHITE), pic(-5, K.WHITE)
	s.pool, s.glow, s.wick = pic(-4, glow, true), pic(-4, glow, true), pic(4, glow, true)
	s.bed, s.shadow = pic(-3, lamp), pic(-2, lamp)
	s.coal, s.low = pic(-1, K.ART .. "ember-coal"), pic(-1, D.ART .. "fire")
	s.seam, s.heart = pic(0), pic(3, nil, true)       -- the coal's own fire in a worn fire's colour, and its pale heart (their pictures are only asked for with one worn: paintScene)
	-- two flames, one on the other: `still` is the first picture, `live` the whole sheet, which the game leafs
	-- through. They change places a frame after it starts, so the sheet itself never shows. In a worn fire's colour
	-- what is hottest in them lies over both as light, so the flame's own heart stays pale.
	local function leafed(g)
		g:SetLooping("REPEAT")
		local leaf = g:CreateAnimation("FlipBook")
		leaf:SetFlipBookRows(4) leaf:SetFlipBookColumns(16) leaf:SetFlipBookFrames(64) leaf:SetDuration(R.BURN)
	end
	local blaze = K.ART .. "ember-blaze"
	s.still, s.live, s.pale, s.paleLive = pic(2, blaze), pic(2, blaze), pic(3, nil, true), pic(3, nil, true)
	function s.flames(on)
		s.leafing = on
		s.live:SetAlpha(on and 1 or 0) s.still:SetAlpha(on and 0 or 1)
		s.paleLive:SetAlpha(on and s.own and 1 or 0) s.pale:SetAlpha(s.own and not on and 1 or 0)
	end
	s.still:SetTexCoord(0, 1 / 16, 0, 1 / 4)
	for _, t in ipairs({ s.live, s.pale, s.paleLive }) do t:SetAllPoints(s.still) end
	s.flames(false)
	s.burn, s.burnPale = K.anim(s.live, leafed), K.anim(s.paleLive, leafed)
	if s.burn then s.burn:SetScript("OnStop", function() if s.burnPale then s.burnPale:Stop() end s.flames(false) end) end
	s.ash = pic(4, K.ART .. "ember-hearth")           -- it stands in broken coals and ash, banked up against its foot
	for i in ipairs(SPECKS) do s.specks[i] = pic(5, glow, true) end
	-- its light breathes, as every ember does
	for i, t in ipairs({ s.glow, s.pool, s.warm }) do
		s.breaths[i] = K.anim(t, function(g)
			g:SetLooping("BOUNCE")
			local a = g:CreateAnimation("Alpha")
			a:SetFromAlpha(1) a:SetToAlpha(0.68) a:SetDuration(K.BREATH / 2) a:SetSmoothing("IN_OUT")
		end)
	end
	-- and now and then a spark comes loose and drifts up
	for i = 1, 7 do
		local t = pic(6, glow, true)
		t:SetAlpha(0)
		local side = (i * 0.618) % 1 - 0.5
		local sp = { t = t, x = side * 34, size = 6 + (i % 3) * 2 }
		sp.fly = K.anim(t, function(g)
			g:SetLooping("REPEAT")
			local long, wait = 2.6 + (i * 0.37) % 1 * 1.2, (i * 0.618) % 1 * 2.4
			local up = g:CreateAnimation("Translation")
			up:SetOffset(side * 84, 128 + (i % 3) * 18) up:SetDuration(long) up:SetStartDelay(wait) up:SetSmoothing("OUT")
			local a, b = g:CreateAnimation("Alpha"), g:CreateAnimation("Alpha")
			a:SetFromAlpha(0) a:SetToAlpha(0.95) a:SetDuration(long * 0.14) a:SetStartDelay(wait)
			b:SetFromAlpha(0.95) b:SetToAlpha(0) b:SetDuration(long * 0.8) b:SetStartDelay(wait + long * 0.16)
		end)
		s.sparks[i] = sp
	end
	-- who a gift brings to lie by it (E.hearth): guest:lay(page, X, Y, W, tall, heat) puts it there and says where the fire
	-- stands then and how big, guest.flame how much of its height the flame keeps, guest:move(on) lets it move or holds it
	s.guest = E.hearth and E.hearth.build(page, pic, NR)
end
R.BURN = 64 / 24            -- seconds for the flame's 64 pictures

local function rest(s)
	if s.burn then s.burn:Stop() end
	for _, g in pairs(s.breaths) do g:Stop() end
	for _, sp in ipairs(s.sparks) do if sp.fly then sp.fly:Stop() end end
end
local function leave(s) rest(s) if s.guest then s.guest:move(false) end end          -- (off the screen)
local function wake(s, stage)
	if not moving() or stage < 2 then return rest(s) end
	local function go(g) if g and not (g.IsPlaying and g:IsPlaying()) then g:Play() return true end end
	if stage < 3 then rest(s) end              -- embers only: they breathe, and nothing burns yet
	for _, g in pairs(s.breaths) do go(g) end
	if stage < 3 then return end
	if go(s.burn) then
		if s.own and s.burnPale then s.burnPale:Play() end
		C_Timer.After(0, function() if s.burn.IsPlaying and s.burn:IsPlaying() then s.flames(true) end end)
	end
	for i, sp in ipairs(s.sparks) do if i <= stage then go(sp.fly) end end
end

-- Lays the scene from the page's top down to `tall`: the zone, the fire standing at (X, Y) at `k` of the painting.
local function paintScene(page, skin, stage, tall)
	local s = page.scene
	local W = pageW - 1
	local own = E.tint("fire")
	if s.own ~= own then
		s.own = own
		if s.burn then s.burn:Stop() end          -- (it burns on in its new colour, below)
		if own then
			s.seam:SetTexture(K.ART .. "ember-coal-fire") s.heart:SetTexture(K.ART .. "ember-coal-heart")
			for _, t in ipairs({ s.pale, s.paleLive }) do t:SetTexture(K.ART .. "ember-blaze-heart") end
			s.pale:SetTexCoord(0, 1 / 16, 0, 1 / 4)
		end
		s.flames(false)
	end
	FIRE = own or EMBER
	local warm = own and D.mix(own, ONE, 0.4)         -- what its embers, sparks and ash take of it
	local X, Y = math.floor(W * 0.687), math.floor(tall - math.max(22, 84 * math.min(1.3, tall / 440)))
	local k = math.max(0.2, math.min(1, 0.6 * math.min(tall / 440, W / 760), (Y - 46) / 480))
	local wide, keep = k / 0.6, 1
	if s.guest then X, Y, k = s.guest:lay(page, X, Y, W, tall, HEAT[stage]) keep = s.guest.flame end
	local z = k / 0.6
	local function at(t, w, h, x, y)
		t:ClearAllPoints() t:SetPoint("CENTER", page, "TOPLEFT", X + x, -(Y + y))
		t:SetSize(w, h)
	end
	local function painted(t, x, y, w, h)      -- by the painting's own points
		t:ClearAllPoints() t:SetPoint("TOPLEFT", page, "TOPLEFT", X + (x - FOOT[1]) * k, -(Y + (y - FOOT[2]) * k))
		t:SetSize(w * k, h * k)
	end
	for _, t in ipairs(s.all) do t:Show() end
	-- the land, at night (a pale theme keeps a paler dusk, so the page and it still belong together)
	local n = skin.light and { 0.74, 0.62, 0.72 } or { 0.36, 0.3, 0.48 }
	local map = here()
	for _, t in ipairs({ s.pic, s.warm }) do
		t:ClearAllPoints() t:SetPoint("TOPLEFT", 0, -1) t:SetSize(W, tall)
		D.view(t, map, W, tall)
	end
	local heat = HEAT[stage]
	s.pic:SetVertexColor(n[1], n[2], n[3], 1)
	s.warm:SetVertexColor(FIRE[1], FIRE[2], FIRE[3], heat * 0.95)
	s.warm:SetShown(s.mask and heat > 0 or false)
	if s.mask then
		s.mask:ClearAllPoints() s.mask:SetPoint("CENTER", page, "TOPLEFT", X, -(Y + 8 * z))
		s.mask:SetSize(700 * wide, 330 * wide)
	end
	local g = skin.ground
	s.side:ClearAllPoints() s.side:SetPoint("TOPLEFT", 0, -1) s.side:SetSize(W, tall)
	s.side:SetTexCoord(0, skin.light and 0.84 or 1, 0, 0.45)
	K.paint(s.side, g, 1)
	s.top:ClearAllPoints() s.top:SetPoint("TOPLEFT", 0, -1) s.top:SetSize(W, 120)
	D.fade(s.top, "VERTICAL", g, 0, g, skin.light and 0.8 or 0.55)
	local low = math.max(40, 96 * z)
	s.foot:ClearAllPoints() s.foot:SetPoint("TOPLEFT", 0, -(tall - low)) s.foot:SetSize(W, low + 2)
	D.fade(s.foot, "VERTICAL", g, 1, g, 0)
	-- its light, its bed of ash and the shadow under it
	at(s.pool, 500 * wide, 110 * wide, 0, 6 * z) K.paint(s.pool, FIRE, 0.62 * heat)
	at(s.glow, 470 * wide, 470 * wide, 0, -100 * z) K.paint(s.glow, FIRE, 0.44 * heat)
	at(s.bed, 330 * z, 50 * z, 0, 2 * z) K.paint(s.bed, { 0.09, 0.055, 0.04 }, 0.95)
	at(s.shadow, 206 * z, 24 * z, 0, 1 * z) K.paint(s.shadow, BLACK, 0.95)
	local w = 0.5 + 0.5 * math.min(1, heat / 0.6)
	at(s.ash, 380 * z, 95 * z, -4 * z, 7 * z)
	if own then s.ash:SetVertexColor(w * warm[1], w * warm[2], w * warm[3], 1) else s.ash:SetVertexColor(w, w * (0.94 + 0.06 * w), w * (1.16 - 0.16 * w), 1) end
	if s.ash.SetDesaturated then
		for _, t in ipairs({ s.ash, s.low, s.still, s.live }) do t:SetDesaturated(own and true or false) end
	end
	for i, t in ipairs({ s.still, s.live, s.low, s.pale, s.paleLive, s.heart }) do
		if not own then K.paint(t, ONE) elseif i < 3 then t:SetVertexColor(K.deep(own)) elseif i == 3 then K.paint(t, warm)
		elseif i == 6 then t:SetVertexColor(own[1] * 0.3 + 0.7, own[2] * 0.3 + 0.7, own[3] * 0.3 + 0.7) else t:SetVertexColor(K.heart(own)) end          -- (white hot in the crack)
	end
	s.flames(s.leafing)          -- (paint wrote their alpha: only one of the two flames is ever seen)
	if own then s.seam:SetVertexColor(K.deep(own)) end
	s.coal:SetTexture(K.ART .. (own and "ember-coal-rock" or "ember-coal"))
	-- the coal, and its flame from the third day on
	local lit = stage >= 3
	s.coal:SetShown(lit) s.still:SetShown(lit) s.live:SetShown(lit) s.low:SetShown(not lit)
	for _, t in ipairs({ s.seam, s.heart, s.pale, s.paleLive, s.wick }) do t:SetShown(lit and own and true or false) end
	if lit then
		for _, t in ipairs({ s.coal, s.seam, s.heart }) do painted(t, COAL[1], COAL[2], COAL[3], COAL[3]) end
		local f = GROW[stage] * keep
		if own then painted(s.wick, WICK[1] - 62, WICK[2] - 50, 124, 100) s.wick:SetVertexColor(own[1] * 0.4 + 0.6, own[2] * 0.4 + 0.6, own[3] * 0.4 + 0.6, 0.62) end          -- (where the flame leaves the stone)
		painted(s.still, WICK[1] + (FLAME[1] - WICK[1]) * f, WICK[2] + (FLAME[2] - WICK[2]) * f, FLAME[3] * f, FLAME[4] * f)
	else
		local q = 315 * k / 246                   -- (Art/dusk-fire: under its five fires the coals with no flame yet)
		s.low:SetTexCoord(stage * 340 / 1024, (stage + 1) * 340 / 1024, 306 / 512, 1)
		s.low:ClearAllPoints() s.low:SetPoint("BOTTOM", page, "TOPLEFT", X + 5 * q, -(Y + 9 * q))
		s.low:SetSize(340 * q, 206 * q)
	end
	for i, p in ipairs(SPECKS) do
		at(s.specks[i], p[3] * 3.4 * z, p[3] * 2.6 * z, p[1] * z, p[2] * z)
		s.specks[i]:SetShown(heat > 0.3)
		K.paint(s.specks[i], warm or { 1, 0.66, 0.3 }, p[4])
	end
	for _, sp in ipairs(s.sparks) do
		if sp.ink ~= (own or EMBER) then sp.ink = own or EMBER K.paint(sp.t, warm or { 1, 0.7, 0.32 }, 1) sp.t:SetAlpha(0) end          -- (seen only while it flies)
		at(sp.t, sp.size * z, sp.size * z, sp.x * z, (-60 - 190 * GROW[math.max(1, stage)] * keep) * z)
	end
	wake(s, stage)
	if s.guest then s.guest:move(moving()) end
end

local function buildFire(page)
	local f = CreateFrame("Frame", nil, page)
	page.fire = f
	f:SetAllPoints()
	f.eyebrow = K.text(f, "body")
	f.eyebrow:SetText("Your fire")
	f.stage = K.text(f, "page")
	f.line = K.text(f, "body")
	f.way, f.lit = K.flat(f, "ARTWORK"), K.flat(f, "ARTWORK", 1)
	K.thin(f.way, "h", 2) K.thin(f.lit, "h", 2)
	for i = 1, 7 do
		R.days[i] = P.coal(f, "ARTWORK", 2)
		R.days[i].rock:SetSize(27, 27)
	end
	f.pale = D.lamp(f, 116, 74, "ARTWORK", 0)          -- on a pale theme a patch of the page's own ground lies under it
	f.gift = K.text(f, "numBig")
	f.pale:SetPoint("CENTER", f.gift, "CENTER")
	f.gift:SetText("+" .. E.SEVENTH)
	f.toward = K.text(f, "body")
	-- the three small things
	f.head = K.text(f, "title")
	for i = 1, 3 do
		local t = tile(CreateFrame("Button", nil, f))
		t.i, t.hot = i, false
		t.icon = K.glyph(t, "scroll", 20, "ARTWORK")
		t.icon:SetPoint("TOPLEFT", 14, -13)
		t.count = K.text(t, "body")
		t.count:SetPoint("LEFT", t.icon, "RIGHT", 6, 0)
		t.ember = t:CreateTexture(nil, "ARTWORK")
		K.stamp(t.ember)
		t.ember:SetSize(19, 19)
		t.ember:SetPoint("CENTER", t, "TOPRIGHT", -21, -23)
		t.gain = K.text(t, "press", "OVERLAY", "RIGHT")
		t.gain:SetPoint("RIGHT", t.ember, "LEFT", -3, 0)
		t.gain:SetText("+" .. E.SMALL)
		t.name = K.text(t, "body")
		t.name:SetWordWrap(false)
		t.bar = D.bar(t, 3)
		t.bar:SetPoint("BOTTOMLEFT", 14, 15) t.bar:SetPoint("BOTTOMRIGHT", -14, 15)
		t:SetScript("OnClick", NR.timed(function(self) E.swap(self.i) end))
		t:SetScript("OnEnter", function(self)
			self.hot = true
			local g = E.smalls()[self.i]
			if g and g.done then K.tip(self, "Done this week", "You get a new one next week.")
			elseif g then K.tip(self, "Swap it", "Click for a different one. Your progress on this one is saved.") end
			drawFire(page, true)
		end)
		t:SetScript("OnLeave", function(self) self.hot = false K.hideTip() drawFire(page, true) end)
		R.tiles[i] = t
	end
	-- what you have to spend
	f.purseHead = K.text(f, "title")
	f.purseHead:SetText("Your embers")
	local p = tile(CreateFrame("Frame", nil, f))
	f.purse = p
	p.mark = p:CreateTexture(nil, "ARTWORK")
	K.stamp(p.mark, true)
	p.mark:SetSize(36, 36)
	p.have = K.text(p, "press")
	p.word = K.text(p, "body")
	p.word:SetText("to spend")
	p.word:SetPoint("LEFT", p.have, "RIGHT", 7, -4.5)          -- (on one foot with the number)
	p.go = K.primary(p, 218, function() E.view = "looks" Book.redraw() end)
	p:EnableMouse(true)
	p:SetScript("OnEnter", function(self)
		local come = { "A day you play  +" .. E.DAY, "Every seventh day  +" .. E.SEVENTH, "A small goal  +" .. E.SMALL }
		if not NR.atSixty then table.insert(come, 3, "A level  +" .. E.LEVEL) end
		K.tip(self, "How you earn embers", table.concat(come, "\n"))
	end)
	p:SetScript("OnLeave", K.hideTip)
	f.swap = K.text(f, "small", "OVERLAY", "RIGHT")
	f.swap:SetText("Click one to swap it.")
end

-- how the days stand: filled of seven, and what is said about it
function R.toward(s)
	local n = s.days % 7
	if n == 0 and s.days > 0 and s.day == E.day() then return 7, ("Seven days played, %d embers earned today."):format(E.SEVENTH) end
	return n, ("%d of 7 days toward your next %d embers."):format(n, E.SEVENTH)
end

-- `only` paints the small things alone: the mouse went over one
function drawFire(page, only)
	local f, skin, s = page.fire, NR.skin(), E.store()
	local goals = E.smalls()
	for i, t in ipairs(R.tiles) do
		local g = goals[i]
		t:SetShown(g and true or false)
		if g then
			local got, need = E.progress(g)
			t:dress(skin, t.hot and "hot" or nil)
			K.setGlyph(t.icon, ICON[g.k] or "scroll")
			K.paint(t.icon, g.done and skin.good or skin.accent)
			t.count:SetText(g.done and "Done" or got .. " of " .. need)
			K.ink(t.count, g.done and skin.good or skin.sub)
			K.ink(t.gain, g.done and skin.dim or skin.accent)
			t.ember:SetAlpha(g.done and 0.5 or 1)
			t.name:SetText(E.SMALLS[g.k].say:format(need))
			K.ink(t.name, g.done and skin.sub or skin.text)
			t.bar:set(g.done and 1 or got / math.max(1, need), skin, g.done and skin.good or nil, g.done and skin.good or nil)
			t.bar.bead:SetShown(got > 0 and not g.done)
		end
	end
	if only then return end
	local W, stage = pageW - 2 * L, E.stage()
	local short, wide = pageH < 520, W >= 700
	-- the dock along the foot
	local th = short and 84 or 98
	local dock = pageH - (short and 138 or 178)
	local purseW = wide and (W >= 800 and 246 or 208) or 0
	local gap = 12
	local room = wide and W - purseW - 22 or W
	local tw = math.floor((room - 2 * gap) / 3)
	local function at(o, point, x, y) o:ClearAllPoints() o:SetPoint(point, page, "TOPLEFT", x, -y) end
	at(f.head, "TOPLEFT", L, dock)
	f.head:SetText(W < 640 and "Three small goals" or "Three small goals, all optional")
	K.ink(f.head, skin.text)
	for i, t in ipairs(R.tiles) do
		at(t, "TOPLEFT", L + (i - 1) * (tw + gap), dock + 34)
		t:SetSize(tw, th)
		t.name:ClearAllPoints()
		t.name:SetPoint("LEFT", t, "TOPLEFT", 14, -(short and 47 or 55))
		fit(t.name, tw - 26, 15.5, 14.5, 13.5, 12.5)
		t.bar:SetPoint("BOTTOMLEFT", 14, short and 12 or 15) t.bar:SetPoint("BOTTOMRIGHT", -14, short and 12 or 15)
		-- (set again now that it has its width)
		local g = goals[i]
		if g then local got, need = E.progress(g) t.bar:set(g.done and 1 or got / math.max(1, need), skin, g.done and skin.good or nil, g.done and skin.good or nil) t.bar.bead:SetShown(got > 0 and not g.done) end
	end
	-- what you have to spend: a tile of its own, or beside the heading on a narrow page
	local p = f.purse
	local right = L + W
	f.purseHead:SetShown(wide)
	K.ink(f.purseHead, skin.text)
	p.have:SetText(tostring(s.have))
	K.ink(p.have, skin.title) K.ink(p.word, skin.soft)
	local all = true
	for _, l in ipairs(E.LOOKS) do if not (s.owned[l.key] or E.DEEDS[l.key]) then all = false break end end
	p.go:set(all and "See your looks" or s.have >= E.COST and ("Choose a look, %d embers"):format(E.COST) or "See the looks")
	p.ground:shown(wide) p.rim:shown(wide)
	p.mark:ClearAllPoints() p.have:ClearAllPoints() p.go:ClearAllPoints()
	if wide then
		at(f.purseHead, "TOPLEFT", right - purseW, dock)
		at(p, "TOPLEFT", right - purseW, dock + 34)
		p:SetSize(purseW, th)
		p:dress(skin, "warm")
		sized(p.have, 30)
		p.mark:SetPoint("CENTER", p, "TOPLEFT", 32, short and -24 or -29)
		p.have:SetPoint("LEFT", p.mark, "RIGHT", 7, 0)
		p.go:SetPoint("BOTTOMLEFT", 14, short and 9 or 12)
		p.go:SetWidth(purseW - 28)
	else
		at(p, "TOPRIGHT", right, dock - 6)
		p:SetSize(236, 34)
		sized(p.have, 20)
		p.go:SetWidth(118)
		p.go:set(all and "Your looks" or s.have >= E.COST and "Choose a look" or "See the looks")
		p.go:SetPoint("RIGHT", 0, 0)
		p.word:SetText("")
		p.have:SetPoint("RIGHT", p.go, "LEFT", -12, 0)
		p.mark:SetPoint("RIGHT", p.have, "LEFT", -2, 0)
	end
	if wide then p.word:SetText("to spend") end
	-- (on a narrow page the purse stands where this would: the tip on each says it too)
	f.swap:SetShown(wide and (f.head:GetStringWidth() or 0) + (f.swap:GetStringWidth() or 0) + 24 <= 3 * tw + 2 * gap)
	K.ink(f.swap, skin.sub)
	at(f.swap, "TOPRIGHT", L + 3 * tw + 2 * gap, dock + 7)
	-- the words beside the fire
	local size = (short or pageW < 700) and 34 or math.floor(48 * math.min(1.3, math.max(1, pageH / 760)))
	local tall = (short and 0 or 20) + size * 1.2 + 26 + (short and 10 or 34) + 27 + (short and 8 or 34)
	local top, free = 92, dock - 92
	local y = top + math.max(0, math.floor((free - tall) * 0.34))
	f.eyebrow:SetShown(not short)
	if not short then at(f.eyebrow, "TOPLEFT", L, y) K.ink(f.eyebrow, skin.sub) y = y + 20 end
	sized(f.stage, size)
	f.stage:SetText(stage == 0 and "No fire yet" or E.STAGES[stage])
	at(f.stage, "LEFT", L - 1, y + size * 0.6)
	K.ink(f.stage, skin.title)
	y = y + math.floor(size * 1.2) + 4
	f.line:SetText(stage >= 7 and ("%d days played. It never burns down."):format(s.days) or LINE[stage])
	at(f.line, "TOPLEFT", L, y)
	K.ink(f.line, skin.soft)
	y = y + 22 + (short and 10 or 34)
	-- seven days, seven coals
	local n, say = R.toward(s)
	local step = math.min(47, math.floor((pageW * 0.44 - 60) / 6.4))
	local x0 = L + 12
	for i, d in ipairs(R.days) do
		local rock, on = d.rock, i <= n
		rock:ClearAllPoints()
		rock:SetPoint("CENTER", page, "TOPLEFT", x0 + (i - 1) * step, -(y + 11))
		d:dye(on and E.tint("fire") or nil)
		if rock.SetDesaturated then rock:SetDesaturated(not on) end
		local v = on and 1 or skin.light and 0.9 or 0.62
		rock:SetVertexColor(v, v, v, on and 1 or 0.8)
	end
	at(f.way, "LEFT", x0, y + 28)
	f.way:SetWidth(6 * step)
	D.fade(f.way, "HORIZONTAL", skin.line, skin.light and 0.3 or 0.18, skin.line, skin.light and 0.3 or 0.18)
	at(f.lit, "LEFT", x0, y + 28)
	f.lit:SetShown(n > 1)
	f.lit:SetWidth(math.max(1, (n - 1) * step))
	D.fade(f.lit, "HORIZONTAL", skin.deep, 1, skin.accent, 1)
	at(f.gift, "LEFT", x0 + 6 * step + 22, y + 11)
	K.ink(f.gift, skin.accent)
	f.pale:SetShown(skin.light and true or false)
	K.paint(f.pale, skin.ground, 0.95)
	f.toward:SetText(say)
	f.toward:SetShown(not short)                       -- (the coals say it, where there is no room for words)
	at(f.toward, "TOPLEFT", L, y + 38)
	K.ink(f.toward, skin.soft)
	paintScene(page, skin, stage, dock + (short and -4 or 10))
end

-- ---------------------------------------------------------------- the looks
-- What each is called and what is said of it. What it changes, and what it asks for, is Embers.lua's (E.DATA, E.DEEDS).
R.KIND = { arrow = "Arrow", card = "Card", pet = "Pet", trail = "Trail", arrive = "Arrival", fire = "Fire", title = "Title" }
local SAY = [[
cinder|Cinder dart|Black glass, broken over a fire that never went out.
frost|Frost dart|Clear ice, and a snowflake at its heart.
dusk|Dusk dart|A sliver of the night sky, held by the moon.
feather|Feather dart|Honey-gold stone and the feathers of a hawk.
petal|Blossom dart|Three petals, one pointing the way.
lantern|Lantern dart|Paper and brass, with a flame inside.
dragon|Dragon dart|A dragon's head. It knows the way.
coal|Live coal|Glowing coals heaped on two corners.
hoar|Hoarfrost|Ice grown over two corners in the night.
moon|Moon glass|A sickle moon hung on your card's corner.
ivy|Ivy|It climbs your card and never lets go.
bloom|Blossom|A cherry branch in flower.
brass|Brass lantern|A small lantern on a brass arm.
hoard|Dragon's egg|Warm to the touch, in a nest of gold.
chick|Phoenix chick|It keeps your card warm.
fox|Snow fox|Softer than new snow.
cat|Night cat|Up all night, asleep all day.
owlet|Forest owlet|Not a morning bird.
bunny|Blossom bunny|It dreams of clover.
panda|Red panda|It naps wherever lanterns glow.
leaf|Jade dragonling|Small today. Give it a hundred years.
spark|Spark trail|Your route glows like a bed of embers.
rime|Frost trail|Snowflakes on a thread of ice along your route.
stars|Starlight trail|Your route by starlight.
moss|Ivy trail|Leaves grow along your route.
petals|Blossom trail|Petals along your route.
lamps|Lantern trail|Paper lanterns float up beside your softly glowing route.
scales|Dragon trail|A small jade dragon walks your route with you.
works|Fireworks|Three small fireworks when you get there.
snow|First snow|A great flake opens, and it begins to snow.
comets|Falling stars|They land, and draw a picture in the sky.
flies|Fireflies|Grass springs up, and they rise out of it.
bower|Petals|A cherry branch flowers and lets its petals go.
skylamps|Sky lanterns|Lanterns rise when you get there.
drake|Dragonfire|A dragon made of fire loops over your arrow.
ghost|Ghostfire|It burns white and quiet.
ice|Frostfire|Cold blue, and it burns all the same.
violet|Duskfire|The last light of the evening.
fey|Fey fire|Green, from deep in the woods.
rose|Blossom fire|It burns the pink of spring.
sun|Sunfire|Gold as noon.
heart|Heartfire|Deep red, and it never tires.
kindled||After your name, at the foot of this book.
steady||After your name, at the foot of this book.
wayfarer||After your name, at the foot of this book.
dragonheart||After your name, at the foot of this book.
far||For stamps from ten zones.
world||For stamps from twenty-five zones.
ever||For thirty days played.
plain-arrow|Plain|The arrow as it comes.
plain-card|Plain|Your card with nothing on it.
plain-pet|No pet|Your card, all to itself.
plain-trail|Plain|The route in your theme's own colours.
plain-arrive|Sparks|A few embers lift off the arrow.
plain-fire|Ember|Your fire as it was lit.
plain-title|No title|Just your name.
]]
-- E.LOOKS: all of them in their order. R.SET: for each kind its eight tiles, the plain one first (it is no look at
-- all: choosing it takes off what you wear).
E.LOOKS, R.SET = {}, {}
local PLAIN = {}
for _, kind in ipairs(E.KINDS) do
	local key = "plain-" .. kind
	PLAIN[key] = { key = key, kind = kind, plain = true }
	R.SET[kind] = { PLAIN[key] }
end
local function lookOf(key) return PLAIN[key or ""] or E.BY[key or ""] end
for key in E.DATA:gmatch("\n%l+ (%l+) ") do
	local l, set = E.BY[key], nil
	set = R.SET[l.kind]
	E.LOOKS[#E.LOOKS + 1], set[#set + 1] = l, l
end
for key, name, tip in SAY:gmatch("([%l%-]+)|([^|\n]*)|([^\n]+)") do
	local l = lookOf(key)
	if name ~= "" then l.name = name end
	l.tip = tip
end
-- a gift goes last of its kind; it is never one still to get, so E.LOOKS does not count it
for _, l in ipairs(E.GIFTS) do R.SET[l.kind][#R.SET[l.kind] + 1] = l end
-- What an earned title still asks for: "7 of 10 stamps". nil: nothing, or no such title.
local function asks(l)
	local have, need = E.deed(l.key)
	if not have or E.owns(l.key) then return nil end
	return have, need, E.DEEDS[l.key][1] == "days" and "days played" or "stamps"
end

-- ---------------------------------------------------------------- their small pictures
-- One frame for each kind on each tile, made when that kind is first turned to. p:dress(look, skin, w, h)
local NIGHT = { 0.07, 0.055, 0.08 }
local function picture(t)
	local p = CreateFrame("Frame", nil, t)
	p:SetPoint("TOPLEFT") p:SetPoint("TOPRIGHT")
	return p
end
-- what glows wants the dark behind it: on a pale theme a soft patch of night, with no edge
local function night(p)
	p.night = { D.lamp(p, 10, 10, "BACKGROUND", 0), D.lamp(p, 10, 10, "BACKGROUND", 1) }
	return function(skin, w, h, k, a)
		for i, t in ipairs(p.night) do
			t:SetShown(skin.light and true or false)
			t:SetPoint("CENTER") t:SetSize(math.min(w - 4, w * (k or 1) * (i == 1 and 1 or 0.8)), h * (i == 1 and 1.05 or 0.86))
			K.paint(t, NIGHT, a or 0.85)
		end
	end
end

-- The arrow, standing still in a look's colours: its own art, as Arrow.lua lays it.
local function arrowPic(parent, bare)
	local a = CreateFrame("Frame", nil, parent)
	local field = {}
	local function art(name, size, layer, sub)
		local t = a:CreateTexture(nil, layer, nil, sub)
		t:SetTexture(name:find("^dusk") and D.ART .. name:sub(6) or K.ART .. "arrow-" .. name)
		t:SetPoint("CENTER")
		field[t] = size
		return t
	end
	local halo, ground, dial, ring = art("dusk-glow", 190, "BACKGROUND", -1), art("ground", 116, "BACKGROUND", 1), art("dial", 114, "ARTWORK", 0), art("ring", 86, "ARTWORK", 0)
	halo:SetShown(not bare) dial:SetShown(not bare)
	local arcs, from = {}, 0
	for i = 1, 6 do
		if not bare and (i == 1 or i == 3) then     -- two parts of six: a good way along
			arcs[#arcs + 1] = art("arc" .. i, 86, "ARTWORK", 1)
			arcs[#arcs]:SetRotation(-from / 64 * 2 * math.pi)
			from = from + 64 / 2 ^ i
		end
	end
	local lamp, dart, shine = art("lamp", 100, "ARTWORK", 2), art("dart", 60, "ARTWORK", 3), art("shine", 60, "ARTWORK", 4)
	K.paint(ground, { 0.05, 0.04, 0.03 }, 1)
	K.paint(ring, { 1, 0.89, 0.75 }, 0.2)
	for _, t in ipairs({ lamp, dart, shine }) do t:SetRotation(bare and 0 or -0.6) end
	a.dart = dart
	function a:dress(look, skin, size)
		self:SetSize(size, size)
		local u = size / 120
		for t, w in pairs(field) do t:SetSize(w * u, w * u) end
		local c = look and look.near or D.mix(skin.light and GOLD or skin.accent, EMBER, skin.light and 0.5 or 0)
		dart:SetTexture(look and (look.art or K.ART .. "ember-dart-" .. look.key) or K.ART .. "arrow-dart")
		local d = (look and 62 or 60) * (bare and 1.32 or 1) * u
		dart:SetSize(d, d) shine:SetSize(d, d)
		K.paint(dart, look and ONE or c)
		shine:SetShown(not look)
		for _, t in ipairs(arcs) do K.paint(t, c) end
		K.paint(lamp, c, look and 0.85 or 0.5)
		K.paint(halo, c, 0.4)
		K.paint(dial, D.mix(c, CREAM, 0.45), 0.78)
	end
	return a
end

local PIC = {}
function PIC.arrow(t)
	local p = picture(t)
	local a = arrowPic(p, true)
	a:SetPoint("CENTER", 0, -2)
	function p:dress(l, skin, w, h) a:dress(not l.plain and l or nil, skin, math.min(w, h) * 1.02) end
	return p
end
-- A small card of your own: the zone and two bars, with the look on its corners.
function PIC.card(t)
	local p = picture(t)
	local c = CreateFrame("Frame", nil, p)
	p.card = c
	c:SetPoint("CENTER", 0, -5)
	p.tile = K.glassPiece(c, "pt", "tile", 16, 7, "BACKGROUND", 0)
	p.view = c:CreateTexture(nil, "BORDER")
	p.view:SetPoint("TOPLEFT", 1, -1) p.view:SetPoint("BOTTOMRIGHT", -1, 1)
	D.cut(c, p.view, "cut-wide")
	p.rim = K.glassPiece(c, "pr", "tilerim", 16, 7, "ARTWORK", 1)
	p.zone = K.text(c, "head", "ARTWORK")
	p.zone:SetPoint("TOPLEFT", 7, -5) p.zone:SetPoint("RIGHT", -5, 0)
	p.zone:SetWordWrap(false)
	p.track, p.fill = K.flat(c, "ARTWORK", 2), K.flat(c, "ARTWORK", 3)
	p.track:SetPoint("BOTTOMLEFT", 8, 9) p.track:SetPoint("BOTTOMRIGHT", -8, 9)
	p.fill:SetPoint("BOTTOMLEFT", 8, 9)
	K.thin(p.track, "h", 2.5) K.thin(p.fill, "h", 2.5)
	p.over = CreateFrame("Frame", nil, c)
	p.over:SetAllPoints()
	p.over:SetFrameLevel((c:GetFrameLevel() or 1) + 2)
	function p:dress(l, skin, w, h)
		local col, bg, z = l.c or skin.accent, skin.bg, math.min(h / 92, w / 156)
		local cw, ch = 112 * z, 62 * z
		self.card:SetSize(cw, ch)
		local v = skin.light and 0.66 or 1          -- on pale paper a pale rim is lost: it deepens, and the zone is written in ink
		self.tile:set(nil, math.min(1, bg[1] + 0.05), math.min(1, bg[2] + 0.05), math.min(1, bg[3] + 0.06), 0.96)
		local seen = not skin.light and D.places()
		self.view:SetShown(seen and true or false)
		if seen then
			D.view(self.view, here(), cw - 2, ch - 2, true)
			self.view:SetVertexColor(0.5, 0.46, 0.5, 1)
		end
		local e = l.plain and skin.line or col
		self.rim:set(nil, e[1] * v, e[2] * v, e[3] * v, l.plain and 0.3 or 0.8)
		self.zone:SetText((GetRealZoneText and GetRealZoneText()) or "")
		self.zone:SetShown(z > 0.5)
		fit(self.zone, cw - 12, 13, 12, 11, 10)
		K.ink(self.zone, skin.light and skin.text or CREAM)
		K.paint(self.track, skin.light and skin.text or CREAM, 0.22)
		self.fill:SetWidth((cw - 16) * 0.58)
		self.fill:SetVertexColor(col[1] * v, col[2] * v, col[3] * v, 1)
		E.corners(self.over, self.card, not l.plain and l or nil, z)
	end
	return p
end
-- The corner of a card for a pet to lie on; that corner is the frame's middle. s:lay(pet, skin, u, wide, tall, held): `u` one
-- of the card's units. At its widest a pet fills 90 of them left of the corner and 23 right, 48 over it and 48 under.
local function perch(parent)
	local s = CreateFrame("Frame", nil, parent)
	s:SetSize(2, 2)
	local c = CreateFrame("Frame", nil, s)
	s.card = c
	s.glow = D.lamp(s, 10, 10, "BACKGROUND", 0)
	s.ground = K.glassPiece(c, "pt", "tile", 16, 9, "BACKGROUND", 0)
	s.rim = K.glassPiece(c, "pr", "tilerim", 16, 9, "ARTWORK", 1)
	s.over = CreateFrame("Frame", nil, c)
	s.over:SetAllPoints()
	s.over:SetFrameLevel((c:GetFrameLevel() or 1) + 2)
	function s:lay(pet, skin, u, wide, tall, held)
		local bg, e, v = skin.bg, pet and pet.c or skin.line, skin.light and 0.66 or 1
		c:SetSize(wide, tall)
		c:ClearAllPoints() c:SetPoint("TOPRIGHT", self, "CENTER", 0, 0)
		self.glow:SetShown(pet and not skin.light and true or false)          -- (a little of its own light behind it: a dark one is lost on a dark page)
		if pet then
			self.glow:SetSize(150 * u, 110 * u)
			self.glow:ClearAllPoints() self.glow:SetPoint("CENTER", self, "CENTER", -32 * u, 16 * u)
			K.paint(self.glow, pet.c, 0.3)
		end
		self.ground:set(nil, math.min(1, bg[1] + 0.05), math.min(1, bg[2] + 0.05), math.min(1, bg[3] + 0.06), 0.96)
		self.rim:set(nil, e[1] * v, e[2] * v, e[3] * v, pet and 0.6 or 0.3)
		E.pet(self.over, c, pet, u, held)
	end
	return s
end
function PIC.pet(t)
	local p = picture(t)
	p.on = perch(p)
	function p:dress(l, skin, w, h, _, one)
		local u = math.min((h - 6) / 97, (one - 16) / 115)          -- (`one`: a plain tile's width, so the pet on a wide one is no bigger)
		local x, y = math.floor(w / 2 + (l.plain and 46 or 35) * u), math.floor(3 + 48 * u)
		self.on:ClearAllPoints() self.on:SetPoint("CENTER", self, "TOPLEFT", x, -y)
		self.on:lay(not l.plain and l or nil, skin, u, math.floor(92 * u), math.floor(h - 1 - y), true)
	end
	return p
end
-- A piece of the route, as your card draws it: the step you are on and the next one.
function PIC.trail(t)
	local p = picture(t)
	p.line, p.grown = D.route(p), D.garland(p, true)
	p.now, p.next = D.now(p, 25), D.mark(p, "go2", 16, "ARTWORK", 2)
	p.now.lamp:Hide()          -- (no light here: every paint of it would give its alpha back)
	function p:dress(l, skin, w, h)
		local z = h / 76
		local inks = l.c and NR.window.routeIn(skin, l.c) or skin
		local whole = not l.plain and l.whole          -- (a dragon gets the room: only the step it is on its way to)
		local x, y1, y2, side = math.floor(w / 2) + 0.5, 16 * z, (whole and 66 or 63) * z, math.floor(25 * z / 2) * 2 + 1
		self.line:lay(inks, x, 0, h, y1, false, D.under(not l.plain and l or nil))
		self.grown:lay(not l.plain and l or nil, skin.light, x, { whole and 4 * z or y1, whole and 0 or 12.5 * z, y2, 8 * z }, z)
		self.now:set("take", inks, side)
		self.now.gem:SetSize(side, side) self.now.rim:SetSize(side, side)
		self.now.gem:SetShown(not whole) self.now.rim:SetShown(not whole)
		self.now.gem:ClearAllPoints() self.now.gem:SetPoint("CENTER", self, "TOPLEFT", x, -y1)
		D.stop(self.next, "go", inks, 16 * z)
		self.next:ClearAllPoints() self.next:SetPoint("CENTER", self, "TOPLEFT", x, -y2)
	end
	return p
end
-- What plays above the arrow's ring, held at its best moment (Art/ember-arrive: four across, two down, as the tiles go).
function PIC.arrive(t)
	local p = picture(t)
	local dark = night(p)
	p.art, p.ring = p:CreateTexture(nil, "ARTWORK", nil, 2), p:CreateTexture(nil, "ARTWORK", nil, 1)
	p.art:SetTexture(K.ART .. "ember-arrive")
	p.ring:SetTexture(K.ART .. "arrow-ring")
	p.ring:SetTexCoord(0, 1, 0, 0.2)
	function p:dress(l, skin, w, h, i)
		local u = math.min((h - 12) / 70, (w - 12) / 112)
		dark(skin, w, h, 0.86, 0.4)
		self.art:SetTexCoord((i - 1) % 4 / 4, ((i - 1) % 4 + 1) / 4, i > 4 and 0.5 or 0, i > 4 and 1 or 0.5)
		self.art:SetSize(112 * u, 56 * u)
		self.art:ClearAllPoints() self.art:SetPoint("TOP", 0, -7)
		self.ring:SetSize(114 * u, 114 * u * 0.2)          -- as it lies on the arrow, so what springs from it touches it
		self.ring:ClearAllPoints() self.ring:SetPoint("TOP", self.art, "BOTTOM", 0, 12.2 * u)
		K.paint(self.ring, skin.light and GOLD or skin.accent, 0.95)
	end
	return p
end
function PIC.fire(t)
	local p = picture(t)
	local dark = night(p)
	p.coal = P.coal(p, "ARTWORK", 1, true)
	p.coal.rock:SetPoint("CENTER", 0, 1)
	function p:dress(l, skin, w, h)
		dark(skin, w, h, 0.5, 0.45)
		self.coal.rock:SetSize(h - 14, h - 14)
		self.coal:dye(l.c)
	end
	return p
end
-- Your name, with the title's own line under it (Art/ember-orn: eight of them, one under the other).
local ORN = { kindled = 0, steady = 1, wayfarer = 2, dragonheart = 3, far = 4, world = 5, ever = 6 }
local function orn(t, key)
	local n, own = ORN[key] or 7, E.BY[key or ""]
	own = own and own.art          -- (a gift's title brings its own)
	t:SetTexture(own or K.ART .. "ember-orn")
	if own then t:SetTexCoord(0, 1, 0, 1) else t:SetTexCoord(0, 1, n / 8, (n + 1) / 8) end
end
function PIC.title(t)
	local p = picture(t)
	p.name = K.text(p, "head", "ARTWORK", "CENTER")
	p.name:SetWordWrap(false)
	p.orn = p:CreateTexture(nil, "ARTWORK")
	p.orn:SetTexture(K.ART .. "ember-orn")
	function p:dress(l, skin, w, h)
		local z = math.min(h / 72, w / 130)
		orn(self.orn, l.key)
		self.name:SetPoint("CENTER", 0, 9 * z)
		self.orn:SetPoint("CENTER", 0, -14 * z)
		self.orn:SetSize(116 * z, 14.5 * z)
		self.name:SetText((UnitName and UnitName("player")) or "You")
		fit(self.name, w - 12, 20, 18, 16, 14, 12)
		K.ink(self.name, skin.soft)
		K.paint(self.orn, skin.title, l.plain and 0.4 or 1)
	end
	return p
end

-- ---------------------------------------------------------------- the fitting room
-- `picked` is the look you clicked; the one under the mouse is tried on over it and falls away again when you
-- go. Ten embers on their way to a look (`going`) hold the page as it was till they land.
local picked, hot, going
local calm = 0              -- till then a second click on the button does nothing: it may be the end of a double click

local turned = "arrow"      -- the kind of look the shelf is turned to
local function known(s, kind) local k = s.wear[kind] local l = k and E.BY[k] return l and l.kind == kind and k or nil end          -- (a gift's folder may be gone)
local function worn(s, kind) local k = known(s, kind) if not (going and going.key == k) then return k end end          -- (one on its way is not yet on)
local function wearing(s, l) if l.plain then return not known(s, l.kind) end return worn(s, l.kind) == l.key end
local function owning(s, l) return l.plain or s.owned[l.key] and not (going and going.key == l.key) end

local function buildRoom(page, f)
	local r = CreateFrame("Frame", nil, f)
	f.room = r
	r.pic = r:CreateTexture(nil, "BACKGROUND", nil, 0)
	r.pic:SetAllPoints()
	r.shade, r.low = K.flat(r, "BACKGROUND", 1), K.flat(r, "BACKGROUND", 2)
	r.shade:SetAllPoints()
	r.low:SetPoint("BOTTOMLEFT") r.low:SetPoint("BOTTOMRIGHT")
	r.low:SetHeight(110)
	D.fade(r.shade, "HORIZONTAL", BLACK, 0.45, BLACK, 0.14)
	D.fade(r.low, "VERTICAL", BLACK, 0.8, BLACK, 0)
	r.still = P.still(r, 300)
	r.arrow = arrowPic(r)
	local over = CreateFrame("Frame", nil, r)          -- the frame round it, over all that stands in it
	over:SetAllPoints()
	over:SetFrameLevel((r.still.over:GetFrameLevel() or 1) + 4)
	r.over = over
	over.rim = K.glassPiece(over, "or", "tilerim", 16, 11, "OVERLAY", 7)
	r.lamp = D.lamp(r, 10, 10, "BACKGROUND", 3)
	r.name, r.title = K.text(over, "head", "ARTWORK", "CENTER"), K.text(over, "head", "ARTWORK", "CENTER")
	r.name:SetWordWrap(false) r.title:SetWordWrap(false)
	r.orn = over:CreateTexture(nil, "ARTWORK")
	r.orn:SetTexture(K.ART .. "ember-orn")
	-- what happens when a look is kindled: a flare, and the puff of embers the arrow gives when you arrive
	r.flare = over:CreateTexture(nil, "ARTWORK", nil, 1)
	r.flare:SetTexture(D.ART .. "glow") r.flare:SetBlendMode("ADD")
	K.paint(r.flare, { 1, 0.66, 0.32 }, 1)
	r.flare:SetAlpha(0)          -- (last: a texture has one alpha, and paint writes it too. Painted after, it stayed lit from the first look you unlocked on)
	r.burst = K.anim(r.flare, function(g)
		local a, b, c = g:CreateAnimation("Alpha"), g:CreateAnimation("Alpha"), g:CreateAnimation("Scale")
		a:SetFromAlpha(0) a:SetToAlpha(0.9) a:SetDuration(0.12)
		b:SetFromAlpha(0.9) b:SetToAlpha(0) b:SetStartDelay(0.12) b:SetDuration(0.75) b:SetSmoothing("OUT")
		c:SetScaleFrom(0.55, 0.55) c:SetScaleTo(1.1, 1.1) c:SetDuration(0.87) c:SetSmoothing("OUT")
	end)
	local function leafed(t, secs)          -- unseen at rest. No SetTexCoord here: the pages may be cut out of whatever part of the sheet is set
		t:SetAlpha(0)
		return K.anim(t, function(g)
			local leaf, seen = g:CreateAnimation("FlipBook"), g:CreateAnimation("Alpha")
			leaf:SetFlipBookRows(8) leaf:SetFlipBookColumns(8) leaf:SetFlipBookFrames(64) leaf:SetDuration(secs)
			seen:SetFromAlpha(1) seen:SetToAlpha(1) seen:SetDuration(secs)
			rawset(g, "both", { leaf, seen })
		end)
	end
	r.puff = over:CreateTexture(nil, "ARTWORK", nil, 2)
	r.rise = leafed(r.puff, 1.2)
	-- an arrival tried on: it plays over the arrow, and again after a breath; with motion off, its best moment stands there
	r.lift, r.held = over:CreateTexture(nil, "ARTWORK", nil, 3), over:CreateTexture(nil, "ARTWORK", nil, 3)
	r.fly = leafed(r.lift, 1)
	r.held:SetTexture(K.ART .. "ember-arrive")
	r.held:Hide()
	-- a fire tried on: the ember itself, where the arrow stands
	r.coal = P.coal(over, "ARTWORK", 1, true)
	r.shadow, r.ash = D.lamp(over, 10, 10, "ARTWORK", 0), over:CreateTexture(nil, "ARTWORK", nil, 4)          -- where it stands, in its own ash
	-- and a pet, closer than it is on the card
	r.perch = perch(over)
end
R.AGAIN = 1.2          -- seconds between one arrival and its next showing
local function lift(r, l)
	local key = l and l.kind == "arrive" and l.key or nil
	r.held:SetShown(key and not moving() and true or false)
	if key then
		for i, o in ipairs(R.SET.arrive) do
			if o == l then r.held:SetTexCoord((i - 1) % 4 / 4, ((i - 1) % 4 + 1) / 4, i > 4 and 0.5 or 0, i > 4 and 1 or 0.5) end
		end
	end
	if not moving() then key = nil end
	if r.lifting == key then return end
	r.lifting = key
	if not r.fly then return end
	r.fly:Stop()
	if not key then return end
	local secs = l.secs or 1.15
	r.lift:SetTexture(K.ART .. (l.plain and "arrow-puff" or "ember-arrive-" .. key))
	for _, a in ipairs(rawget(r.fly, "both") or {}) do a:SetDuration(secs) end
	local turn = {}
	r.turn = turn
	local function go()
		if r.turn ~= turn or r.lifting ~= key then return end
		if not r:IsVisible() or not moving() then r.lifting = nil return end
		K.play(r.fly)
		C_Timer.After(secs + R.AGAIN, go)
	end
	go()
end

-- Where a kind of look sits in the room, from its middle: where the ten embers land.
local function spotOf(r, kind)
	if kind == "arrow" or kind == "arrive" or kind == "fire" or kind == "pet" then return r.arrow, 0, 0
	elseif kind == "title" then return r.title, 0, 0
	elseif kind == "trail" then return r.still.now or r.still, 0, 0 end
	return r.still.card, 0, (r.still.card:GetHeight() or 0) * 0.3
end

local function land(page)
	local f, r = page.looks, page.looks.room
	local g = going
	going = nil
	calm = (GetTime and GetTime() or 0) + 1
	drawLooks(page)
	if not (g and moving() and r:IsVisible()) then return end
	local o, x, y = spotOf(r, E.BY[g.key].kind)
	for _, t in ipairs({ r.flare, r.puff }) do t:ClearAllPoints() end
	r.flare:SetPoint("CENTER", o, "CENTER", x, y) r.flare:SetSize(300, 300)
	r.puff:SetTexture(K.ART .. "arrow-puff")
	r.puff:SetPoint("BOTTOM", o, "CENTER", x, y) r.puff:SetSize(190, 95)
	K.play(r.burst) K.play(r.rise)
	return f
end

-- Kindles the picked look. The ledger has it at once; the ten embers are only the show.
R.FLY, R.EACH = 0.52, 0.045
local function kindle(page)
	local f, l = page.looks, lookOf(picked)
	if not l or l.plain or going or E.owns(l.key) or E.store().have < E.COST then return end
	local show = moving() and f.room:IsVisible() and f.count.mark.GetCenter
	going = { key = l.key, from = E.store().have, gone = 0 }
	if not show then going = nil end
	if not E.kindle(l.key) then going = nil return end
	if not show then calm = (GetTime and GetTime() or 0) + 1 return end
	local mine = going
	local o, ox, oy = spotOf(f.room, l.kind)
	local x0, y0 = f.count.mark:GetCenter()
	local x1, y1 = o:GetCenter()
	if x0 and x1 then
		local dx, dy = x1 + ox - x0, y1 + oy - y0
		for i = 1, E.COST do
			local t = f.fly[i]
			if not t then
				t = f.top:CreateTexture(nil, "OVERLAY", nil, 3)
				t:SetTexture(D.ART .. "glow") t:SetBlendMode("ADD")
				K.paint(t, { 1, 0.74, 0.4 }, 1)
				t:SetSize(20, 20)
				t:SetPoint("CENTER", f.count.mark, "CENTER")
				t:SetAlpha(0)
				t.go = K.anim(t, function(g)       -- across first and then down (or up): it flies a bow, not a line
					t.across, t.down = g:CreateAnimation("Translation"), g:CreateAnimation("Translation")
					t.come, t.leave = g:CreateAnimation("Alpha"), g:CreateAnimation("Alpha")
					local wait = 0.05 + (i - 1) * R.EACH
					for _, a in ipairs({ t.across, t.down }) do a:SetDuration(R.FLY) a:SetStartDelay(wait) end
					t.across:SetSmoothing("OUT") t.down:SetSmoothing("IN")
					t.come:SetFromAlpha(0) t.come:SetToAlpha(1) t.come:SetDuration(0.08) t.come:SetStartDelay(wait)
					t.leave:SetFromAlpha(1) t.leave:SetToAlpha(0) t.leave:SetDuration(0.06) t.leave:SetStartDelay(wait + R.FLY - 0.06)
				end)
				f.fly[i] = t
			end
			if t.go then
				t.across:SetOffset(dx + (i % 3 - 1) * 9, 0)
				t.down:SetOffset(0, dy + (i % 2 == 0 and 7 or -7))
				K.play(t.go)
			end
		end
	end
	for i = 1, E.COST do
		C_Timer.After(0.05 + (i - 1) * R.EACH, function()
			if going == mine then mine.gone = i f.count.have:SetText(tostring(mine.from - i)) end
		end)
	end
	C_Timer.After(0.05 + (E.COST - 4) * R.EACH + R.FLY, function() if going == mine then land(page) end end)
end

local function buildLooks(page)
	local f = CreateFrame("Frame", nil, page)
	page.looks = f
	f:SetAllPoints()
	f.fly = {}
	buildRoom(page, f)
	f.top = CreateFrame("Frame", nil, f)              -- the embers fly over everything
	f.top:SetAllPoints()
	f.top:SetFrameLevel((f.room.over:GetFrameLevel() or 1) + 10)
	-- how many you have
	local n = CreateFrame("Frame", nil, f)
	f.count = n
	n:SetSize(10, 10)
	n.word = K.text(n, "body", "OVERLAY", "RIGHT")
	n.word:SetText("to spend")
	n.have = K.text(n, "press", "OVERLAY", "RIGHT")
	n.have:SetPoint("RIGHT", n.word, "LEFT", -7, 2.5)
	n.mark = n:CreateTexture(nil, "ARTWORK")
	K.stamp(n.mark, true)
	n.mark:SetSize(30, 30)
	n.mark:SetPoint("RIGHT", n.have, "LEFT", -5, 0)
	-- the words about the one you look at, and the button
	f.name, f.say, f.cost = K.text(f, "big"), K.text(f, "body"), K.text(f, "small")
	for _, t in ipairs({ f.name, f.say, f.cost }) do t:SetWordWrap(false) end
	f.go = K.primary(f, 170, function()
		local l = lookOf(picked)
		if not l or l.plain or going or (GetTime and GetTime() or 0) < calm then return end
		if E.owns(l.key) then E.wear(l.key) else kindle(page) end
	end)
	f.off = K.pill(f, "Take it off", 170, nil, function()
		if picked and not going and (GetTime and GetTime() or 0) >= calm and E.owns(picked) then E.wear(picked) end
	end)
	-- the shelf
	f.turns = {}
	for _, kind in ipairs(E.KINDS) do if kind ~= "pet" or E.pets() then          -- (no such row in a copy without their folder)
		local b = CreateFrame("Button", nil, f)
		b.kind = kind
		b.text = K.text(b, "body", "OVERLAY", "CENTER")
		b.text:SetPoint("CENTER", 0, 1)
		b.text:SetText(R.KIND[kind])
		b.line = K.flat(b, "ARTWORK")
		K.thin(b.line, "h", 2)
		b.line:SetPoint("BOTTOMLEFT") b.line:SetPoint("BOTTOMRIGHT")
		b:SetScript("OnClick", NR.timed(function(self) R.turn(self.kind) end))
		b:SetScript("OnEnter", function(self) K.ink(self.text, NR.skin().title) end)
		b:SetScript("OnLeave", function(self) K.ink(self.text, self.kind == turned and NR.skin().title or NR.skin().sub) end)
		f.turns[#f.turns + 1] = b
	end end
	local most = 0
	for _, set in pairs(R.SET) do most = math.max(most, #set) end
	for i = 1, most do
		local t = tile(CreateFrame("Button", nil, f))
		t:SetHitRectInsets(-4, -4, -4, -4)          -- (tile meets tile: in a gap between two, the room went back to the one you chose and flashed)
		t.pics = {}
		t.name = K.text(t, "small", "OVERLAY", "CENTER")
		t.name:SetWordWrap(false)
		t.tag = K.text(t, "tiny", "OVERLAY", "CENTER")
		-- a click on one you own wears it, and on the plain one takes off what you wear; any other is chosen, and the button does the rest
		t:SetScript("OnClick", NR.timed(function(self)
			if going then return end
			local l, s = self.look, E.store()
			picked, calm = l.key, 0
			local on = known(s, l.kind)
			if l.plain and on then E.wear(on) elseif s.owned[l.key] and on ~= l.key then E.wear(l.key) else drawLooks(page) end
		end))
		t:SetScript("OnEnter", NR.timed(function(self) hot = self.look.key if not going then drawLooks(page) end end))
		t:SetScript("OnLeave", NR.timed(function(self) if hot == self.look.key then hot = nil end if not going then drawLooks(page) end end))
		R.looks[i] = t
	end
end
-- Turns the shelf to another kind of look, to the one of it you wear.
function R.turn(kind)
	if going or not R.SET[kind] or kind == turned then return end
	turned, picked, hot = kind, nil, nil
	Book.redraw()
end

-- The room itself: what you wear, with the look on show over it.
local function paintRoom(f, x, y, w, h, l)
	local r, skin, s = f.room, NR.skin(), E.store()
	r:SetShown(w > 0)
	if w <= 0 then return end
	local on = {}
	local sig = { skin.key, w, h, here() or 0, l.kind == "fire" and 1 or l.kind == "pet" and 2 or 0, UnitLevel and UnitLevel("player") or 0 }
	for _, kind in ipairs(E.KINDS) do
		on[kind] = E.BY[worn(s, kind) or ""]
		if l.kind == kind then on[kind] = not l.plain and l or nil end
		sig[#sig + 1] = on[kind] and on[kind].key or "-"
	end
	if not E.pets() then on.pet = nil end
	local held = l.kind == "pet" and l.key ~= picked and not wearing(s, l)          -- (one you only point at sleeps on without a breath: its whole breath is a big picture)
	sig[#sig + 1] = held and "held" or "-"
	sig = table.concat(sig, " ")
	lift(r, l)
	r:ClearAllPoints() r:SetPoint("TOPLEFT", x, -y)
	r:SetSize(w, h)
	if rawget(r, "sig") == sig and rawget(r, "ink") == skin.accentOf then return end
	r.sig, r.ink = sig, skin.accentOf
	D.view(r.pic, here(), w, h, false, 0.62)
	r.pic:SetVertexColor(0.86, 0.8, 0.84, 1)
	K.cut(r.over, "cut", skin, 11, "all", skin.ground)
	r.over.rim:set(nil, skin.line[1], skin.line[2], skin.line[3], skin.light and 0.3 or 0.16)
	-- the card to the left, as large as fits, the arrow over your name to its right; in a tall room under it, side by side
	local tall = h > w * 1.1
	local side = tall and 0 or math.max(150, math.min(230, w * 0.36))
	local ears = on.pet or l.kind == "pet"          -- a pet's ears stay inside the room, over the card
	r.still:paint(skin.key, tall and w - 44 or w - side - 22, h - (tall and 150 or 34) - (ears and 40 or 0), { mine = true, card = on.card and on.card.c, cardLook = on.card, petLook = on.pet, petHeld = held,
		trail = on.trail and on.trail.c, trailLook = on.trail, fire = on.fire and on.fire.c or false })
	local cw, ch = r.still:GetWidth() or 0, r.still:GetHeight() or 0
	r.still:ClearAllPoints()
	local top = math.max(tall and 8 or 10, tall and 0 or math.floor((h - ch) / 2) - 2, ears and math.ceil(48 * (r.still.k or 1)) + 4 or 0)
	r.still:SetPoint("TOPLEFT", tall and math.floor((w - cw) / 2) or 22, -top)
	local ax, ay, size, cx, ny, room
	if tall then
		local mid = math.floor((ch + 8 + h) / 2)
		size = math.min(118, h - ch - 30)
		ax, ay = math.floor(w * 0.28), mid
		cx, ny, room = math.floor(w * 0.71), mid - 21, w * 0.5
	else
		cx, room = math.floor(22 + cw + (w - 22 - cw) / 2), w - 38 - cw
		size = math.min(150, (w - 22 - cw) * 0.72, h * 0.36)
		ax, ay, ny = cx, math.floor(h * 0.29), math.floor(h * 0.67)
	end
	r.arrow:ClearAllPoints()
	r.arrow:SetPoint("CENTER", r, "TOPLEFT", ax, -ay)
	r.arrow:dress(on.arrow, skin, size)
	local fire, u = l.kind == "fire", size / 120
	local pet = l.kind == "pet" and on.pet or nil
	r.arrow:SetAlpha((fire or pet) and 0 or 1)
	r.coal.rock:SetShown(fire) r.shadow:SetShown(fire) r.ash:SetShown(fire)
	r.coal.rock:SetSize(size * 1.15, size * 1.15)
	local foot = tall and ay or math.floor(ny - 34 - size * 0.54)          -- it stands on the ground, just over your name
	r.coal.rock:ClearAllPoints() r.coal.rock:SetPoint("CENTER", r, "TOPLEFT", ax, -foot)
	r.shadow:SetSize(size * 1.7, size * 0.36)
	r.shadow:ClearAllPoints() r.shadow:SetPoint("CENTER", r, "TOPLEFT", ax, -(foot + size * 0.47))
	K.paint(r.shadow, BLACK, 1)
	if fire then
		local c = l.c or ONE
		r.ash:SetTexture(K.ART .. "ember-hearth")
		r.ash:SetSize(size * 1.5, size * 0.375)
		r.ash:ClearAllPoints() r.ash:SetPoint("CENTER", r, "TOPLEFT", ax, -math.floor(foot + size * 0.47))
		if r.ash.SetDesaturated then r.ash:SetDesaturated(l.c and true or false) end
		r.ash:SetVertexColor(0.5 + c[1] * 0.5, 0.5 + c[2] * 0.5, 0.5 + c[3] * 0.5)
	end
	-- a pet closer up: between the room's top and your name; in a tall room under the card, over your name. Where that would
	-- be no closer than on the card itself, only your name is there
	if tall and pet then
		cx, room = math.floor(w / 2), w - 24
		ax, ny = cx, h - (on.title and 66 or 44)
	end
	local foot_, head = ny - (tall and 12 or 24), tall and top + ch + 12 or 10
	local q = math.min(2, (foot_ - head) / 97, (tall and w - 24 or w - 42 - cw) / 130)
	local close = pet and q >= (tall and 1.25 * (r.still.k or 1) or 0.4)
	if tall and pet and not close then ny = math.floor((top + ch + h) / 2) - 16 end
	q = math.max(0.4, q)
	r.perch:SetShown(close and true or false)
	r.perch:ClearAllPoints() r.perch:SetPoint("CENTER", r, "TOPLEFT", math.floor(ax + 37 * q), -math.floor((head + foot_) / 2))
	r.perch:lay(close and pet or nil, skin, q, math.floor(98 * q), math.floor(46 * q), held)
	r.coal:dye(fire and l.c or nil)
	for _, t in ipairs({ r.lift, r.held }) do
		t:SetSize(112 * u, 56 * u)
		t:ClearAllPoints() t:SetPoint("BOTTOM", r.arrow, "CENTER", 0, 45 * u)
	end
	r.lamp:ClearAllPoints()
	r.lamp:SetPoint("CENTER", r, "TOPLEFT", cx, -(ny + 16))
	r.lamp:SetSize(math.min(room + 40, 300), 150)
	K.paint(r.lamp, { 0.05, 0.04, 0.03 }, 0.8)
	r.name:ClearAllPoints() r.name:SetPoint("CENTER", r, "TOPLEFT", cx, -(on.title and ny or ny + 14))
	r.name:SetText((UnitName and UnitName("player")) or "You")
	fit(r.name, room, 24, 21, 18, 15)
	K.ink(r.name, CREAM)
	r.title:SetShown(on.title and true or false) r.orn:SetShown(on.title and true or false)
	r.title:ClearAllPoints() r.title:SetPoint("CENTER", r, "TOPLEFT", cx, -(ny + 25))
	if on.title then
		r.title:SetText(on.title.name)
		fit(r.title, room, 17, 15, 13)
		local ink = NR.skin().light and GOLD or NR.skin().title          -- (silver on a silver look)
		K.ink(r.title, ink)
		orn(r.orn, on.title.key)
		r.orn:ClearAllPoints() r.orn:SetPoint("CENTER", r, "TOPLEFT", cx, -(ny + 46))
		r.orn:SetSize(math.min(136, room), math.min(136, room) / 8)
		K.paint(r.orn, ink, 0.95)
	end
end

function drawLooks(page)
	local f, skin, s = page.looks, NR.skin(), E.store()
	local W, H = pageW - 2 * L, pageH
	-- which look the page is about: the one under the mouse, else the one you clicked, else one you wear
	picked = picked or worn(s, turned) or "plain-" .. turned
	local key = going and going.key or hot or picked
	local l = lookOf(key)
	-- the counter
	local n = f.count
	n:ClearAllPoints() n:SetPoint("RIGHT", page, "TOPLEFT", L + W, -82)
	n.word:ClearAllPoints() n.word:SetPoint("RIGHT")
	sized(n.have, 26)
	n.have:SetText(tostring(going and going.from - going.gone or s.have))
	K.ink(n.have, skin.title) K.ink(n.word, skin.soft)
	-- the shelf: the seven kinds to turn to, and under them the eight of the one it is turned to; beside the room, or
	-- over it where the page is small
	local beside = W >= 600 and H >= 560
	local cols, shelfW, tw, th, x0, y0
	local rx, ry, rw, rh, wy, ww, low
	if beside then
		cols, shelfW = 2, math.floor(math.max(318, math.min(480, W * 0.4)) / 2) * 2
		tw = shelfW / 2 - 4
		x0, y0 = L + W - shelfW, 106
		th = math.min(190, math.floor((H - 64 - y0 - 32 - 24) / 4))
		rx, ry, rw = L, 108, W - shelfW - 24
		low = rw < 420                                -- no room for the button beside the words: it goes under them
		rh = y0 + 32 + 4 * th + 24 - ry - (low and 116 or 72)          -- (its button ends level with the last tile)
		wy, ww = ry + rh + 7, rw
	else
		cols, shelfW = 4, W
		tw = math.floor((W - 24) / 4)
		x0, y0 = L, 92
		th = math.floor(math.min(112, (H - 92 - y0 - 32 - 14) / 2))
		local foot_ = y0 + 32 + 2 * th + 8
		local free = H - 92 - foot_
		rx, ry, rw, rh = L, foot_ + 6, free >= 230 and W or 0, free - 12
		wy, ww = H - 84, W
	end
	local wide_ = 0
	for _, b in ipairs(f.turns) do wide_ = wide_ + math.ceil(b.text:GetStringWidth() or 40) end
	local gap = (shelfW - wide_) / (#f.turns - 1)          -- the first over the first tile's edge, the last over the last one's
	if not beside then          -- (on a small page what you have to spend ends their row)
		n:ClearAllPoints() n:SetPoint("RIGHT", page, "TOPLEFT", L + W, -(y0 + 11))
		gap = math.min(34, (shelfW - wide_ - math.ceil((n.word:GetStringWidth() or 60) + (n.have:GetStringWidth() or 30)) - 66) / (#f.turns - 1))
	end
	local x = x0
	for _, b in ipairs(f.turns) do
		local on = b.kind == turned
		b:SetSize(math.ceil(b.text:GetStringWidth() or 40), 24)
		b:ClearAllPoints() b:SetPoint("TOPLEFT", page, "TOPLEFT", math.floor(x + 0.5), -y0)
		b:SetHitRectInsets(-gap / 2, -gap / 2, -4, -4)
		x = x + b:GetWidth() + gap
		K.ink(b.text, on and skin.title or skin.sub)
		K.paint(b.line, skin.accent, on and 0.95 or 0)
	end
	-- eight tiles fill the shelf. A gift goes under them, as wide as they are together, and they all give it a little of their height.
	local count = #R.SET[turned]
	local rows = math.ceil(count / cols)
	th = math.floor(8 / cols * (th + 8) / rows) - 8
	for i = count + 1, #R.looks do R.looks[i]:Hide() end
	for i, t in ipairs(R.looks) do
		local look = R.SET[turned][i]
		t:SetShown(look and true or false)
		if not look then break end
		t.look = look
		local k, j = math.floor((i - 1) / cols), (i - 1) % cols
		local one, tw = tw, i == count and j == 0 and shelfW or tw
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", page, "TOPLEFT", x0 + j * (tw + 8), -(y0 + 32 + k * (th + 8)))
		t:SetSize(tw, th)
		local own, on_, on = owning(s, look), wearing(s, look), look.key == key
		t:dress(skin, on and "on" or on_ and "worn" or nil)
		local said = th >= 74
		for kind, p in pairs(t.pics) do p:SetShown(kind == turned) end
		if not t.pics[turned] then t.pics[turned] = PIC[turned](t) end
		t.pic = t.pics[turned]
		local ph = th - (said and 38 or 20)
		t.pic:SetHeight(ph)
		t.pic:dress(look, skin, tw, ph, i, one)
		local have, need, what = asks(look)
		t.pic:SetAlpha((own or on or not have and s.have >= E.COST) and 1 or 0.72)
		t.name:SetText(look.name)
		t.name:ClearAllPoints() t.name:SetPoint("CENTER", t, "BOTTOM", 0, said and 27 or 12)
		fit(t.name, tw - 8, 15, 14, 13, 12, 11)
		K.ink(t.name, (own or on) and skin.text or skin.sub)
		t.tag:SetShown(said)
		t.tag:SetText(on_ and "In use" or have and ("%d of %d %s"):format(have, need, what) or look.plain and "Always yours" or look.gift and "A gift" or own and "Yours" or E.COST .. " embers")
		t.tag:ClearAllPoints() t.tag:SetPoint("CENTER", t, "BOTTOM", 0, 11)
		K.ink(t.tag, on_ and skin.accent or own and skin.good or skin.light and skin.sub or skin.dim)
	end
	paintRoom(f, rx, ry, rw, rh, l)
	page.note:SetText(rw > 0 and (turned == "pet" and "A pet sleeps on your card. Point to try one, click to choose." or VIEWS[2][3]) or "Click a look to choose it.")          -- (a small book has no room to try one on in)
	-- what it is, and what a click does
	local own, on, chosen = owning(s, l), wearing(s, l), key == picked or going
	local have, need, what = asks(l)
	f.name:SetText(l.plain and l.name == "Plain" and "Plain " .. R.KIND[l.kind]:lower() or l.name) f.say:SetText(l.tip)
	local less = E.COST - s.have
	f.cost:SetText(going and "It is yours to keep." or l.plain and (on and "Always yours. You are using it now." or "Always yours. Click it to go back to it.")
		or on and "Yours to keep. You are using it now." or own and "Yours to keep."
		or have and "Earned by playing, never bought."
		or less > 0 and ("You have %d of its %d embers."):format(s.have, E.COST) or "Once you have it, you keep it.")
	local function put(o, point, x, y) o:ClearAllPoints() o:SetPoint(point, page, "TOPLEFT", x, -y) end
	put(f.name, "TOPLEFT", L, wy) put(f.say, "TOPLEFT", L, wy + 32) put(f.cost, "TOPLEFT", L, wy + 52)
	local wide = low and ww or ww - 184
	fit(f.name, wide, 26, 23) fit(f.say, wide, 15.5, 14.5, 13.5, 12.5) fit(f.cost, wide, 14.5, 13.5, 12.5)
	K.ink(f.name, skin.title) K.ink(f.say, skin.soft) K.ink(f.cost, skin.sub)
	f.go:SetHeight(34) f.off:SetSize(170, 34)
	local bx, by = low and L + 170 or L + ww, wy + (low and 75 or 31)
	put(f.go, "TOPRIGHT", bx, by) put(f.off, "TOPRIGHT", bx, by)
	f.go:SetShown(chosen and not on and not l.plain and true or false)
	f.off:SetShown(chosen and on and not l.plain and true or false)
	if going then f.go:set("Unlocking")
	elseif own then f.go:set("Use it")
	elseif have then f.go:set(("%d more %s"):format(need - have, what == "stamps" and (need - have == 1 and "stamp" or "stamps") or need - have == 1 and "day" or "days"), true)
	elseif less > 0 then f.go:set(("%d more ember%s"):format(less, less == 1 and "" or "s"), true)
	else f.go:set(("Unlock for %d embers"):format(E.COST)) end
end

-- ---------------------------------------------------------------- the page

local function build(page)
	page.tabs = {}
	for i, v in ipairs(VIEWS) do
		local b = CreateFrame("Button", nil, page)
		b.view = v[1]
		b.text = K.text(b, "title", "OVERLAY", "CENTER")
		b.text:SetPoint("CENTER")
		b.text:SetText(v[2])
		b.line = K.flat(b, "ARTWORK")
		K.thin(b.line, "h", 2)
		b.line:SetPoint("BOTTOMLEFT", 6, 0) b.line:SetPoint("BOTTOMRIGHT", -6, 0)
		b:SetScript("OnClick", NR.timed(function(self)
			E.view = self.view
			Book.redraw()
		end))
		b:SetScript("OnEnter", function(self) K.ink(self.text, NR.skin().title) end)
		b:SetScript("OnLeave", function(self) K.ink(self.text, (E.view or "fire") == self.view and NR.skin().title or NR.skin().sub) end)
		page.tabs[i] = b
	end
	buildScene(page)
	page:HookScript("OnHide", function()
		leave(page.scene)
		hot = nil
		if going then going = nil end
	end)
end

local function draw(page)
	local skin = NR.skin()
	local view = VIEWS[1]
	for _, v in ipairs(VIEWS) do if v[1] == E.view then view = v end end
	local right = -(Book.PANE_R + 34)          -- level with the title, left of the close cross
	for i = #page.tabs, 1, -1 do
		local b = page.tabs[i]
		local on = b.view == view[1]
		b:SetSize(math.ceil((b.text:GetStringWidth() or 70) + 24), 30)
		b:ClearAllPoints()
		b:SetPoint("TOPRIGHT", page, "TOPRIGHT", right, -17)
		right = right - b:GetWidth() - 6
		K.ink(b.text, on and skin.title or skin.sub)
		K.paint(b.line, skin.accent, on and 0.95 or 0)
	end
	K.herald(page, "Rewards", pageW + right - Book.INK_L - 24)
	page.note:SetText(view[3])
	-- each half is built the first time you look at it
	if view[1] ~= "fire" then
		leave(page.scene)
		for _, t in ipairs(page.scene.all) do t:Hide() end
	end
	if view[1] == "fire" and not rawget(page, "fire") then buildFire(page) end
	if view[1] == "looks" and not rawget(page, "looks") then buildLooks(page) end
	if rawget(page, "fire") then page.fire:SetShown(view[1] == "fire") end
	if rawget(page, "looks") then page.looks:SetShown(view[1] == "looks") end
	if view[1] == "stamps" then return NR.stamps.show(page, pageW, pageH) end
	if rawget(page, "stamps") then page.stamps:Hide() end
	if view[1] == "fire" then drawFire(page) else drawLooks(page) end
end

Book.add("embers", { label = "Rewards", glyph = "ember", title = "Rewards", name = "NakisRoadEmbers", build = build, draw = draw, still = true,
	opened = function() picked, hot = nil, nil E.earn(true) end,
	layout = function(_, w, h) pageW, pageH = w, h or pageH end })
E.page = function() return Book.pages.embers end
