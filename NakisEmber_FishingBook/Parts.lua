-- The pieces only the pages use: lines with an icon, gauges, the map, waters, the link that leads. The rest of the kit
-- (NakisEmber_Fishing/Kit.lua) is in from a login for whoever has the ring on, so what the ring never needs stands here.
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local K = NR.kit
local J = NR.fishing.j

-- One thing to a line: its icon, its name, and a figure at the right edge
function J.itemRow(parent, h, size)
	local r = CreateFrame("Button", nil, parent)
	r:SetHeight(h or 30)
	r.item, r.press, r.about, r.does = false, false, false, false
	r.hot = J.wash(r, "soft", 0.1)
	r.hot:Hide()
	size = size or math.min(28, (h or 30) - 4)
	r.plate = J.plate(r, size)
	r.plate:EnableMouse(false)
	r.plate:SetPoint("LEFT", 0, 0)
	r.right = J.text(r, "fig", "ink", "RIGHT")
	r.right:SetPoint("RIGHT", -2, 0)
	r.name = J.text(r, "body")
	r.name:SetWordWrap(false)
	r.name:SetPoint("LEFT", size + 9, 0)
	r.name:SetPoint("RIGHT", r.right, "LEFT", -8, 0)
	r.sub = J.text(r, "small", "soft")
	r.sub:SetWordWrap(false)
	r.sub:Hide()
	-- r:set(id, "42%", "under the name", { caught = })
	function r:set(id, right, sub, o)
		self.item = id
		self.plate:set(id, o)
		local W = J.know
		local f = W and W.fish and W.fish(id)
		self.name:SetText(W and W.name and W.name(id) or f and f.name or "")
		J.ink(self.name, J.quality(f and f.q))
		self.right:SetText(right or "")
		self.name:ClearAllPoints()
		if sub then
			self.name:SetPoint("BOTTOMLEFT", self, "LEFT", size + 9, -1)
			self.name:SetPoint("RIGHT", self.right, "LEFT", -8, 0)
			self.sub:ClearAllPoints()
			self.sub:SetPoint("TOPLEFT", self, "LEFT", size + 9, -1)
			self.sub:SetPoint("RIGHT", self.right, "LEFT", -8, 0)
			self.sub:SetText(sub)
		else self.name:SetPoint("LEFT", size + 9, 0) self.name:SetPoint("RIGHT", self.right, "LEFT", -8, 0) end
		self.sub:SetShown(sub and true or false)
		return self
	end
	r:SetScript("OnEnter", function(self) self.hot:Show() J.itemTip(self) end)
	r:SetScript("OnLeave", function(self) self.hot:Hide() J.itemEnds(self) end)
	r:SetScript("OnClick", NR.timed(function(self) if not J.itemClick(self) and self.press then self.press(self) end end))
	return r
end

-- ---------------------------------------------------------------- how far along
-- A gauge is a line drawn in ink: thin where you have still to go, thick where you have been, a mark where you are.
-- g:set(at, from, to, { 50, 75 }) with the notches named under it
function J.gauge(parent, w)
	local g = CreateFrame("Frame", nil, parent)
	g:SetSize(w, 34)
	g.w = w
	g.track = J.line(g, "soft", 0.55)
	g.track:SetPoint("LEFT", 0, 6)
	g.track:SetPoint("RIGHT", 0, 6)
	g.been = J.art(g, "stroke", "ARTWORK", 1)
	g.been:SetHeight(7)
	g.been:SetPoint("LEFT", 0, 6)
	J.paint(g.been, "teal", 0.95)
	g.you = J.hook(g, 24, "OVERLAY")
	g.notch = {}
	function g:set(at, from, to, notches)
		local span = math.max(1, to - from)
		local f = math.max(0, math.min(1, (at - from) / span))
		local x = math.floor(self.w * f + 0.5)
		self.been:SetShown(x > 2)
		self.been:SetWidth(math.max(3, x))
		self.been:SetTexCoord(0, math.max(0.02, f), 0, 1)
		self.you:ClearAllPoints()
		self.you:SetPoint("CENTER", self, "LEFT", math.max(4, math.min(self.w - 4, x)), 10)
		notches = notches or { from, to }
		for i, v in ipairs(notches) do
			local n = self.notch[i]
			if not n then
				n = { tick = J.line(self, "soft", 0.7, "w"), t = J.text(self, "small", "faint", "CENTER") }
				n.tick:SetHeight(7)
				self.notch[i] = n
			end
			local nx = math.floor(self.w * (v - from) / span + 0.5)
			n.tick:ClearAllPoints()
			n.tick:SetPoint("TOP", self, "LEFT", nx, 5)
			n.t:ClearAllPoints()
			n.t:SetPoint(nx <= 0 and "TOPLEFT" or nx >= self.w and "TOPRIGHT" or "TOP", self, "LEFT", nx, -3)
			n.t:SetText(v)
			J.ink(n.t, at >= v and "ink" or "faint")
			n.tick:Show() n.t:Show()
		end
		for i = #notches + 1, #self.notch do self.notch[i].tick:Hide() self.notch[i].t:Hide() end
		return self
	end
	return g
end

-- A thing to do: a box drawn by hand, its tick, its words, how far you are
function J.goal(parent)
	local g = CreateFrame("Frame", nil, parent)
	g:SetHeight(30)
	g.box = J.art(g, "box", "ARTWORK")
	g.box:SetSize(20, 20)
	g.box:SetPoint("LEFT", 0, 0)
	J.paint(g.box, "ink", 0.85)
	g.tick = J.icon(g, "tick", 24, "ember", "ARTWORK", 1)
	g.tick:SetPoint("CENTER", g.box, "CENTER", 3, 3)
	g.sub = J.text(g, "fig", "faint", "RIGHT")
	g.sub:SetPoint("RIGHT", 0, 0)
	g.t = J.text(g, "body")
	g.t:SetWordWrap(false)
	g.t:SetPoint("LEFT", 30, 0)
	g.t:SetPoint("RIGHT", g.sub, "LEFT", -8, 0)
	function g:set(words, done, sub)
		self.t:SetText(words)
		J.ink(self.t, done and "soft" or "ink")
		self.tick:SetShown(done and true or false)
		self.sub:SetText(sub or "")
		return self
	end
	return g
end

-- ---------------------------------------------------------------- the zone, printed
-- The game's own map of a zone in brown ink on the page, its edges lost in the paper. m:show(map);
-- m:clear() m:pin("catch", x, y, { size = 16, ink = "teal", tip = fn or words, fn = click }) ... m:done()
function J.map(parent, w, h)
	local m = CreateFrame("Frame", nil, parent)
	w, h = math.floor(w), math.floor(h)
	m:SetSize(w, h)
	m.zone = false
	m.chart = K.chart(m)
	rawset(m.chart, "crop", true)
	m.chart:SetPoint("TOPLEFT", 6, -6)
	m.chart:SetPoint("BOTTOMRIGHT", -6, 6)
	m.cw, m.ch = w - 12, h - 12
	-- the game's map is dark: a light laid over it makes a print of it
	m.light = J.paint(J.art(m.chart, "tag", "BORDER"), { 0.46, 0.38, 0.28 }, 1)
	m.light:SetTexCoord(0.3, 0.7, 0.3, 0.7)      -- (its plain middle: a piece of paper, laid on as light)
	m.light:SetBlendMode("ADD")
	m.light:SetAllPoints(m.chart)
	-- the paper over the map's rim: nine pieces, so the ragged edge keeps its size
	m.edge = CreateFrame("Frame", nil, m)
	m.edge:SetAllPoints()
	m.edge:SetFrameLevel(m.chart:GetFrameLevel() + 1)
	m.rim = K.slice(m.edge, 256, 64, 34, "ARTWORK", 1, true):place(0)
	m.rim:set(J.ART .. "mapedge", 1, 1, 1, 1)
	m.over = CreateFrame("Frame", nil, m)
	m.over:SetAllPoints(m.chart)
	m.over:SetFrameLevel(m.edge:GetFrameLevel() + 1)
	m.none = J.text(m.over, "note", "soft", "CENTER")
	m.none:SetPoint("CENTER")
	m.none:SetText("The game has no map of this place")
	m.pins, m.used = {}, 0
	function m:show(zone, x, y, span)                  -- (all of it, or a part round a spot)
		self.zone = zone
		local ok = self.chart:view(zone, x or 50, y or 50, span or 100, self.cw, self.ch, 0.95, 0.82, 0.62)
		for _, t in ipairs(self.chart.tiles) do if t.SetDesaturated then t:SetDesaturated(true) end end
		self.none:SetShown(not ok)
		return ok
	end
	function m:at(x, y) return self.chart:pt(x, y) end
	function m:clear() self.used = 0 end
	function m:pin(name, x, y, o)
		if not (x and y) then return end
		o = o or {}
		self.used = self.used + 1
		local p = self.pins[self.used]
		if not p then
			p = CreateFrame("Button", nil, self.over)
			p.halo = J.art(self.over, "dot", "ARTWORK")          -- (on the map itself: a mark's paper never lies on its neighbour)
			p.halo:SetPoint("CENTER", p, "CENTER")
			p.i = J.icon(p, "catch", 16, "ink", "OVERLAY")
			p.i:SetPoint("CENTER")
			p.tip, p.fn = false, false
			p:SetScript("OnEnter", function(self)
				J.paint(self.i, "ember")
				local tip = self.tip
				if type(tip) == "function" then NR.tips.box(self, tip, "ANCHOR_RIGHT") elseif tip then K.tip(self, tip) end
			end)
			p:SetScript("OnLeave", function(self) J.paint(self.i, self.ink) J.tipEnds(self) end)
			p:SetScript("OnClick", NR.timed(function(self, b) if self.fn then self.fn(self, b) end end))
			self.pins[self.used] = p
		end
		local s = o.size or 16
		local px, py = self.chart:pt(x, y)
		p:SetSize(s + 4, s + 4)
		p:ClearAllPoints()
		p:SetPoint("CENTER", self.over, "TOPLEFT", math.floor(px + 0.5), -math.floor(py + 0.5))
		p.ink, p.tip, p.fn = o.ink or "ink", o.tip or false, o.fn or false
		J.setIcon(p.i, name)
		p.i:SetSize(s, s)
		J.paint(p.i, p.ink)
		p.halo:SetSize(s * 1.7, s * 1.7)
		p.halo:SetShown(o.halo ~= false)
		p:SetFrameLevel(self.over:GetFrameLevel() + 1 + (o.top or 0))
		p:Show()
		return p
	end
	function m:done() for i = self.used + 1, #self.pins do self.pins[i]:Hide() self.pins[i].halo:Hide() end return self end
	return m
end

-- a line that runs over: set to lines of about one length, so that no word is left alone on the last
function J.even(fs, wide)
	fs:SetWidth(wide)
	local long = fs:GetUnboundedStringWidth() or 0
	if long > wide then fs:SetWidth(math.min(wide, math.ceil(long / math.ceil(long / wide)) + 44)) end
end

-- ---------------------------------------------------------------- waters
-- One water to a line: its name, what is worth knowing under it, three of what bites there, and how many casts in a
-- hundred land. A click leads you there. r:set({ map, x, y, name, sub, chance, ids, tip })
function J.waterRow(parent, h)
	local r = CreateFrame("Button", nil, parent)
	r:SetHeight(h or 44)
	r.spot, r.lead = false, false
	r.hot = J.wash(r, "soft", 0.1)
	r.hot:Hide()
	r.i = J.icon(r, "wave", 22, "teal")
	r.i:SetPoint("LEFT", 2, 0)
	r.right = J.text(r, "fig", "ink", "RIGHT")
	r.right:SetPoint("RIGHT", -2, 0)
	r.right:SetWidth(40)
	r.pl = {}
	for k = 1, 3 do
		local p = J.plate(r, 30)
		p:SetPoint("RIGHT", -46 - (3 - k) * 33, 0)
		-- the three lie edge to edge under the pointer, and the row stays lit while it is on one of them
		p:SetHitRectInsets(-1, -2, -6, -6)
		p:HookScript("OnEnter", function() r:light(true) end)
		p:HookScript("OnLeave", function() r:light(false) end)
		p.press = function() r:GetScript("OnClick")(r) end
		r.pl[k] = p
	end
	r.name = J.text(r, "body", "teal")
	r.name:SetWordWrap(false)
	r.sub = J.text(r, "small", "soft")
	r.sub:SetWordWrap(false)
	function r:set(w)
		self.spot = w
		local on = J.leading(w.map, w.x, w.y)
		J.setIcon(self.i, on and "compass" or w.icon or "wave")
		J.paint(self.i, on and "ember" or "teal")
		J.ink(self.name, self.over and "ember" or w.x and "teal" or "ink")
		self.name:SetText(w.name or "")
		self.sub:SetText(w.sub or "")
		self.right:SetText(w.right or w.chance and ("%d%%"):format(w.chance) or "")
		local ids = w.ids or {}
		local shown = math.min(3, #ids)
		for k = 1, 3 do
			local id = ids[k - (3 - shown)]
			self.pl[k]:SetShown(id and true or false)
			if id then self.pl[k]:set(id, w.plate) end
		end
		local room = -50 - shown * 33
		self.name:ClearAllPoints() self.sub:ClearAllPoints()
		if w.sub and w.sub ~= "" then
			self.name:SetPoint("BOTTOMLEFT", self, "LEFT", 32, -1)
			self.sub:SetPoint("TOPLEFT", self, "LEFT", 32, -1)
			self.sub:SetPoint("RIGHT", self, "RIGHT", room, 0)
		else self.name:SetPoint("LEFT", 32, 0) end
		self.name:SetPoint("RIGHT", self, "RIGHT", room, 0)
		return self
	end
	r.over, r.comes, r.goes = false, false, false
	function r:light(on)
		if self.over == on then return end
		self.over = on
		self.hot:SetShown(on)
		if self.spot and self.spot.x then J.ink(self.name, on and "ember" or "teal") end
		local tell = on and self.comes or not on and self.goes
		if tell then tell(self) end
	end
	r:SetScript("OnEnter", function(self)
		self:light(true)
		local w = self.spot
		if not w then return end
		local tip = w.tip
		if type(tip) == "function" then NR.tips.box(self, tip, "ANCHOR_RIGHT")
		else K.tip(self, tip or (w.x and (J.leading(w.map, w.x, w.y) and "Stop leading" or "Take me there")),
			not tip and w.chance and (w.chance >= 100 and "Nothing gets away from you here." or ("At your skill, %d of 100 casts land something here."):format(w.chance)) or nil, "ANCHOR_TOP") end
	end)
	r:SetScript("OnLeave", function(self)
		self:light(false)                                   -- (onto one of its icons: that one lights it again before anything is drawn)
		J.tipEnds(self)
	end)
	r:SetScript("OnHide", function(self) self:light(false) end)
	r:SetScript("OnClick", NR.timed(function(self) local w = self.spot if w and w.press then w.press(w) elseif w and w.x then J.lead(w.map, w.x, w.y, w.name) end end))
	return r
end

-- the link every page leads with: l:to(map, x, y, name)
function J.leadLink(parent, role)
	local l
	l = J.link(parent, "Take me there", function(self) if self.map then J.lead(self.map, self.x, self.y, self.place) end end, { icon = "compass", role = role })
	l.map, l.x, l.y, l.place = false, false, false, false
	function l:to(map, x, y, name)
		self.map, self.x, self.y, self.place = map or false, x or false, y or false, name or false
		self:SetShown(map and x and y and true or false)
		if map and x and y then self:set(J.leading(map, x, y) and "Stop leading" or "Take me there") end
		return self
	end
	return l
end
