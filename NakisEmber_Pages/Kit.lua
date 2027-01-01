-- Embertrace Pages (loaded on demand): the kit's controls that only the pages use (Kit.lua has the
-- rest): a pill fitted to its words, and a grid of colour swatches (Settings).

local NR = _G.EmbertracePagesHost
if not NR or not NR.kit then return end
local K = NR.kit
local keep = K.keep

-- A pill at least as wide as its words and a margin either side: the game's face runs wider
-- than a width picked by eye.
function K.fit(b, least)
	local need = math.ceil((b.t:GetStringWidth() or 0) + 24)
	b:SetWidth(math.max(least or 0, need))
	return b
end

local function swatchBox(t, self) t.title(self.name) end      -- a colour says its name
-- A grid of colour swatches, one picked. choices: { key, name, {r, g, b} } (no colour: the
-- road's own, drawn as a three-colour dot). Hover for the name.
function K.swatches(parent, choices, get, set, perRow)
	local f = CreateFrame("Frame", nil, parent)
	f.cells = {}
	f.perRow = perRow or 8
	f.rowsHigh = 22 * math.ceil(#choices / f.perRow) - 2
	for i, c in ipairs(choices) do
		local b = CreateFrame("Button", nil, f)
		b:SetSize(20, 20)
		b.key, b.name = c[1], c[2]
		b.ring = K.glyph(b, "ring", 20, "BACKGROUND", 1)
		b.ring:SetAllPoints()
		b.dot = K.glyph(b, "cap", 14, "ARTWORK", 1)
		b.dot:SetPoint("CENTER")
		local rgb = c[3]
		if rgb then b.dot:SetVertexColor(rgb[1], rgb[2], rgb[3])
		else
			b.dot:SetVertexColor(0.8, 0.84, 0.9)
			b.dot2 = K.glyph(b, "cap", 7, "OVERLAY", 1)      -- the road: silver far, gold near, green there
			b.dot2:SetPoint("CENTER")
			b.dot2:SetVertexColor(0.45, 0.9, 0.5)
		end
		b:SetScript("OnClick", NR.timed(function() set(c[1]) f:refresh() end))
		b:SetScript("OnEnter", function(self)
			self.hot = true
			f:refresh()
			NR.tips.box(self, swatchBox, "ANCHOR_TOP")
		end)
		b:SetScript("OnLeave", function(self) self.hot = false f:refresh() NR.tips.leave() end)
		f.cells[i] = b
	end
	function f:refresh()
		local now, skin = get(), NR.skin()
		for _, b in ipairs(self.cells) do
			local on = b.key == now
			if on then K.paint(b.ring, skin.accent, 1)
			elseif b.hot then K.paint(b.ring, skin.text, 0.75)
			else K.paint(b.ring, skin.dim, 0.45) end
		end
	end
	function f:style() self:refresh() end
	function f:spread(total)
		local step = math.min(26, math.floor(total / self.perRow))
		for i, b in ipairs(self.cells) do
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", ((i - 1) % self.perRow) * step, -math.floor((i - 1) / self.perRow) * 22)
		end
		self:SetSize(step * self.perRow, self.rowsHigh)
	end
	f:spread(160)
	return keep(f)
end

-- The head of a page about you (Splits, Rewards): with a title worn it is your name and that title, and the page's own
-- name goes before the line under it. `room`: how wide it may be; where that is too narrow the page keeps its own name.
local function tint(c)
	local function n(v) return math.floor(v * 255 + 0.5) end
	return ("|cff%02x%02x%02x"):format(n(c[1]), n(c[2]), n(c[3]))
end
function K.herald(page, word, room)
	local E, fs, had = NR.embers, page.title, rawget(page, "pageWord")
	local name = UnitName and UnitName("player")
	local l = name and E and E.worn("title")
	fs:SetWordWrap(false)
	if l then fs:SetText(tint(NR.skin().text) .. name .. "|r " .. l.name) end
	local fits = l and select(2, K.shrink(fs, room, { "page", "pane" }))
	rawset(page, "pageWord", fits and word or nil) rawset(page, "pageRoom", room)
	if not fits then fs:SetText(word) K.shrink(fs, room, { "page" }) end
	if E and had ~= rawget(page, "pageWord") then E.bookTitle(NR.skin()) end          -- (at the foot of the rail it need not stand twice)
end

NR.onSkin(function()          -- (the name wears the look's own ink)
	local B = NR.book
	for _, key in ipairs({ "splits", "embers" }) do
		local p = B.isOpen(key) and B.pages[key].frame
		if p and rawget(p, "pageWord") then K.herald(p, rawget(p, "pageWord"), rawget(p, "pageRoom")) end
	end
end)

-- The parts of one page, as words level with its title: K.tabs(page, { { key, words }, ... }, turn).
-- t:place(w) seats them left of the close cross, or under the title where the page is too narrow for both
-- (true then); t:paint(skin, now) inks them. The same shapes as the Professions page's own.
function K.tabs(page, views, turn)
	local B = NR.book
	local t = CreateFrame("Frame", nil, page)
	t:SetFrameLevel((page:GetFrameLevel() or 1) + 8)
	t:SetHeight(30)
	t.under, t.now = false, false
	t.list = {}
	for i, v in ipairs(views) do
		local b = CreateFrame("Button", nil, t)
		b.view = v[1]
		b.text = K.text(b, "title", "OVERLAY", "CENTER")
		b.text:SetPoint("CENTER")
		b.text:SetText(v[2])
		b.line = K.flat(b, "ARTWORK")
		K.thin(b.line, "h", 2)
		b.line:SetPoint("BOTTOMLEFT", 6, 0) b.line:SetPoint("BOTTOMRIGHT", -6, 0)
		b:SetScript("OnClick", NR.timed(function(self) turn(self.view) end))
		b:SetScript("OnEnter", function(self) K.ink(self.text, NR.skin().title) end)
		b:SetScript("OnLeave", function(self) K.ink(self.text, t.now == self.view and NR.skin().title or NR.skin().soft) end)
		t.list[i] = b
	end
	function t:place(w, word)
		if word then
			local wide = 0
			for _, b in ipairs(self.list) do
				local f = K.typeOf("title", NR.skin())
				K.setFont(b.text, f[1], f[2])
				wide = wide + math.ceil(b.text:GetStringWidth() or 60) + 28
			end
			K.herald(page, word, w - B.INK_L - 30 - B.PANE_R - 34 - wide)
		end
		local free = w - B.INK_L - (page.title:GetStringWidth() or 160) - 30 - B.PANE_R - 34
		local gap, wide = 24, 0
		for _, role in ipairs({ "title", "body", "small" }) do
			wide = 0
			for _, b in ipairs(self.list) do
				local f = K.typeOf(role, NR.skin())
				K.setFont(b.text, f[1], f[2])
				wide = wide + math.ceil(b.text:GetStringWidth() or 60) + gap + 4
			end
			if wide <= free then break end
			gap = 14
		end
		self.under = wide > free
		self:ClearAllPoints()
		self:SetPoint("TOPLEFT", page, "TOPLEFT", self.under and B.INK_L - gap / 2 or w - B.PANE_R - 34 - wide, self.under and -58 or -17)
		self:SetWidth(wide)
		local at = 0
		for _, b in ipairs(self.list) do
			b:SetSize(math.ceil(b.text:GetStringWidth() or 60) + gap, 30)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", at, 0)
			at = at + b:GetWidth() + 4
		end
		return self.under
	end
	function t:paint(skin, now)
		self.now = now
		for _, b in ipairs(self.list) do
			K.ink(b.text, b.view == now and skin.title or skin.soft)
			K.paint(b.line, skin.accent, b.view == now and 0.95 or 0)
		end
		return self.under
	end
	return t
end
