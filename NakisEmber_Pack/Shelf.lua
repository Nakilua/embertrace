-- The list beside a seller's window: what this seller can fill, what it costs, and one button for all of it.
-- A click on a line buys that line alone. What is filled gets a tick. Shift at a seller leaves it closed.
local NR = _G.EmbertracePackHost
if not NR or not NR.pack then return end
local P = NR.pack
local H = {}
P.shelf = H

H.WIDTH, H.ROW = 270, 44
local f, rows, shown = nil, {}, nil

-- "5s", not "5s 0c"
local function money(c) return NR.train and NR.train.coins and NR.train.coins(c) or NR.town.money(c) end

local function row(i)
	local K = NR.kit
	local r = CreateFrame("Button", nil, f)
	r:SetSize(H.WIDTH - 24, H.ROW)
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(28, 28)
	r.icon:SetPoint("LEFT", 4, 0)
	r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	r.price = K.text(r, "small", "OVERLAY", "RIGHT")
	r.price:SetPoint("TOPRIGHT", -4, -5)
	r.name = K.text(r, "body")
	r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 8, 5)
	r.name:SetPoint("RIGHT", r.price, "LEFT", -8, 0)
	r.name:SetWordWrap(false)
	r.sub = K.text(r, "small")
	r.sub:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -1)
	r.sub:SetPoint("RIGHT", r, "RIGHT", -4, 0)
	r.sub:SetWordWrap(false)
	r.tick = K.glyph(r, "done", 12, "OVERLAY")
	r.tick:SetPoint("RIGHT", -4, 0)
	r.glow = K.flat(r, "BACKGROUND", 1)
	r.glow:SetAllPoints()
	r:SetScript("OnEnter", function(self)
		local o = self.offer
		if not o then return end
		self.glow:Show()
		K.tip(self, o.name, o.amount > 0 and ("Click to buy %d for %s."):format(o.amount, money(o.cost)) or nil)
	end)
	r:SetScript("OnLeave", function(self) self.glow:Hide() K.hideTip() end)
	r:SetScript("OnClick", NR.timed(function(self)
		if self.offer and P.buy(self.offer) > 0 then H.draw() end
	end))
	rows[i] = r
	return r
end

local function build()
	local K, S = NR.kit, NR.small
	f = CreateFrame("Frame", "EmbertracePack", UIParent)
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	S.head(f, "Put this away", function() f:Hide() end)
	f.all = K.primary(f, H.WIDTH - 32, function()
		local bought = 0
		for _, o in ipairs(shown or {}) do bought = bought + P.buy(o) end
		if bought > 0 then H.draw() end
	end)
	f.arrive = K.arrive(f, 0.25, 6, nil, true)
	f:Hide()
end

function H.draw()
	if not (f and f:IsShown() and shown) then return end
	local K, D, S = NR.kit, NR.dusk, NR.small
	local skin = S.paint(f, H.WIDTH)
	f.title:SetText("Pack for the road")
	local y = S.under(f) + 6
	local total, open = 0, 0
	for i, o in ipairs(shown) do
		local r = rows[i] or row(i)
		r.offer = o
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", 12, -y)
		r.icon:SetTexture(o.icon)
		r.name:SetText(o.name)
		K.ink(r.name, skin.text)
		local have = P.have and P.have[o.key] or o.have
		local coming = P.coming(o.key)
		if o.packed then
			r.said = (("Packed. You have %d."):format(have))
		elseif coming then
			r.said = ("Buying...")
		elseif o.why == "money" and o.amount == 0 then
			r.said = (("You have %d. Not enough coin yet."):format(have))
		elseif o.why == "bags" and o.amount == 0 then
			r.said = (("You have %d. Your bags are full."):format(have))
		else
			r.said = (("You have %d. Buys %d more."):format(have, o.amount))
		end
		r.sub:SetText(r.said)
		K.ink(r.sub, skin.sub)
		r.price:SetText((not o.packed and o.amount > 0) and money(o.cost) or "")
		K.ink(r.price, skin.soft)
		r.tick:SetShown(o.packed and true or false)
		K.paint(r.tick, skin.accent)
		-- a tick arrives softly, once, one line after another (at once under Calm)
		if o.packed and not r.ticked then K.fade(r.tick, 0, 1, 0.2 + 0.06 * (i - 1)) end
		r.ticked = o.packed or nil
		D.fade(r.glow, "HORIZONTAL", skin.accent, 0.16, skin.accent, 0.02)
		r.glow:Hide()
		r:Show()
		-- the line under the mouse keeps its wash and its words true
		if r.IsMouseOver and r:IsMouseOver() then r:GetScript("OnEnter")(r) end
		if not o.packed and not coming and o.amount > 0 then total, open = total + o.cost, open + 1 end
		y = y + H.ROW + 4
	end
	for i = #shown + 1, #rows do rows[i]:Hide() end
	f.all:ClearAllPoints()
	f.all:SetPoint("TOP", 0, -(y + 8))
	f.all.off = open == 0
	local all = true
	for _, o in ipairs(shown) do all = all and o.packed end
	f.all.t:SetText(open > 0 and ("Buy %s, %s"):format(open > 1 and "all" or "it", money(total)) or all and "All packed" or "Nothing to buy")
	f.all:style(skin)
	f:SetSize(H.WIDTH, y + 8 + K.PRIMARY_H + S.PAD)
end

-- After your bags, or your purse, change (bought here or in the game's own window): every line is worked out
-- again. What no longer needs filling keeps its place with a tick.
function H.refresh()
	if not (f and f:IsShown() and shown) then return end
	local fresh = {}
	for _, o in ipairs(P.offers()) do fresh[o.key] = o end
	for i, o in ipairs(shown) do
		if not P.coming(o.key) then
			local n = fresh[o.key]
			if n then shown[i] = n
			else o.packed, o.amount, o.cost = (P.have[o.key] or 0) >= o.usual * P.TOPUP, 0, 0 end
		end
	end
	H.draw()
end

-- What the lines say now (for /ember selftest and the tests).
function H.lines()
	local out = {}
	for i = 1, shown and #shown or 0 do out[i] = rows[i].said end
	return out
end

function H.hide()
	shown = nil
	if f then f:Hide() end
end

function H.open()
	H.hide()
	if P.off or (IsShiftKeyDown and IsShiftKeyDown()) then return false end
	local function show()
		local offers = P.offers()
		if #offers == 0 then return false end
		if not f then build() end
		shown = offers
		f:ClearAllPoints()
		if MerchantFrame and MerchantFrame:IsShown() then
			f:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", 8, 0)
		else
			f:SetPoint("LEFT", UIParent, "CENTER", 120, 0)
		end
		f:Show()
		H.draw()
		f.arrive()
		return true
	end
	-- (the game may not know a seller's things the instant the window opens: one more look, then it is left alone)
	if show() then return true end
	if C_Timer and C_Timer.After then
		C_Timer.After(0.6, NR.timed(function()
			if not shown and MerchantFrame and MerchantFrame:IsShown() then show() end
		end, "packing"))
	end
	return false
end

NR.onSkin(function() H.hide() end)
