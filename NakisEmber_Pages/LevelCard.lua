-- Embertrace Pages (loaded on demand): the level-up card. When a level brings new spells, a small card
-- sits above the main card for a while: "Level 18: 4 new spells", their icons, what they cost
-- all together (green when you can pay it now, quiet when you can't yet) and where your
-- trainer is. "Take me there" turns the arrow to the trainer until you open the trainer's
-- window; "Later" puts the card away. It goes by itself after LC.SHOW seconds.
-- What it says comes from Train.lua (the same spells T.dingText names). Never in combat: a
-- level reached in a fight waits until the fight is over (for a little while). Never on top
-- of another slip: the newest one shows, the other is put away. Quiet keeps it still (no rise,
-- no fade). The frame is made the first time a card shows; nothing runs while none is up. Loaded
-- by NakisEmber/Polish.lua the first time a level brings new spells (it catches the level-up).

local NR = _G.EmbertracePagesHost
if not NR then return end
local K, S, D = NR.kit, NR.small, NR.dusk
local LC = {}
NR.levelCard = LC

LC.SHOW = 30               -- seconds the card stays
LC.WAIT = 180              -- seconds a level reached in combat still gets its card once the fight ends
LC.ICONS = 10              -- icons at most; the count in the title says the rest
LC.ICON, LC.GAP = 42, 12   -- an icon and the gap between two; many of them share the row smaller
local card, seq, held = nil, 0, nil

local function inCombat()
	return (InCombatLockdown and InCombatLockdown()) or (UnitAffectingCombat and UnitAffectingCombat("player")) or false
end
local function now() return GetTime and GetTime() or 0 end

-- The trainer's zone or city: the game's name for the map, else the one the guide ships.
local function mapName(m)
	local info = m and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(m)
	if info and info.name then return info.name end
	local Ga = NR.gathering
	return m and Ga and Ga.zoneName and Ga.zoneName(m) or nil
end

local function texture(spell)
	local CS = C_Spell
	if CS and CS.GetSpellTexture then
		local ok, t = pcall(CS.GetSpellTexture, spell)
		if ok and t then return t end
	end
	if GetSpellTexture then
		local ok, t = pcall(GetSpellTexture, spell)
		if ok and t then return t end
	end
	return "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- What a level brings: { level, spells = { rows }, cost = copper, afford = true/false/nil,
-- trainer = { npc, name, side, map, x, y }, near = true when you stand by it, where = zone }.
-- nil when the level brings no spell.
function LC.info(level)
	local T = NR.train
	if not (T and T.pending and level) then return nil end
	local fresh = {}
	for _, r in ipairs(T.pending()) do if r[1] == level then fresh[#fresh + 1] = r end end
	if #fresh == 0 then return nil end
	local cost = 0
	for _, r in ipairs(fresh) do cost = cost + (tonumber(r[5]) or 0) end
	local have = GetMoney and GetMoney()
	local t, d = T.nearest()
	local afford                     -- nil when there is no price to pay or the purse can't be read
	if cost > 0 and have then afford = have >= cost end
	return { level = level, spells = fresh, cost = cost, afford = afford, have = have,
		trainer = t, near = (t and d and d <= T.NEAR) and true or false, where = t and mapName(t[4]) }
end

-- The card's words: title, the money line (and whether it reads as good news), the trainer line.
-- With `pg` the trainer's name wears the people ink and the place the places'.
-- A small count in words ("two new spells"): the title's old-style 1 reads as an i.
LC.COUNT = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine" }
function LC.words(info, pg)
	local n = #info.spells
	local title = ("Level %d: %s new %s"):format(info.level, LC.COUNT[n] or tostring(n), n == 1 and "spell" or "spells")
	local money, good
	if info.cost > 0 then
		local coin = NR.train.coin      -- the game's own coins: "60s" can read as seconds
		local coins = ("%s %s"):format(coin(info.cost), n == 1 and "to learn it" or "for all of them")
		if info.afford then money, good = coins, true
		elseif info.afford == false then money = ("%s, you have %s"):format(coins, coin(info.have or 0))
		else money = coins end
	end
	local who
	local t = info.trainer
	local name = t and (pg and (NR.hex(NR.wordInk("who", pg)) .. t[2] .. "|r") or t[2])
	if t and info.near then who = ("Your trainer, %s, is right here"):format(name)
	elseif t then who = info.where and ("Your trainer: %s, in %s"):format(name, pg and (NR.hex(NR.wordInk("place", pg)) .. info.where .. "|r") or info.where) or "Your trainer: " .. name
	else who = "At your class trainer" end
	return title, money, good, who
end

local function build()
	local win = NakisRoadWindow
	card = CreateFrame("Frame", "NakisRoadLevelCard", win)
	card:SetFrameLevel((win.GetFrameLevel and win:GetFrameLevel() or 1) + 60)
	card:EnableMouse(true)
	S.head(card)
	card.title:SetPoint("RIGHT", -S.PAD, 0)
	card.icons = {}
	card.money = K.text(card, "body")
	card.who = K.text(card, "body")
	card.lead = K.primary(card, 128, function() LC.lead() end)
	card.lead:SetPoint("BOTTOMLEFT", S.PAD, S.PAD)
	card.lead:set("Take me there", false, "Trainers teach your class its new spells. The arrow takes you to yours, and goes back to your route once you've opened the trainer's window.")
	card.lead:SetWidth(math.ceil((card.lead.t:GetStringWidth() or 90) + 36))
	card.later = K.textButton(card, "Later", 40, "body", nil, function() LC.hide() end)
	card.later.rest = "soft"
	card.later:SetWidth(math.ceil(card.later.t:GetStringWidth() or 34))
	card.later:SetPoint("RIGHT", card, "BOTTOMRIGHT", -S.PAD, S.PAD + K.PRIMARY_H / 2)
	card.arrive = K.arrive(card, 0.3, 6, nil, true)
	card:Hide()
end

local function icon(k)
	local i = card.icons[k]
	if i then return i end
	i = D.icon(card, LC.ICON)
	i:EnableMouse(true)
	i:SetScript("OnEnter", function(self)
		local r = self.row
		if not r then return end
		if not NR.tips.item(self, { spell = r[2] }, nil, "ANCHOR_TOP") then      -- a client without the spell's box: its name
			NR.tips.box(self, function(b) b.title(r[3]) end, "ANCHOR_TOP")
		end
	end)
	i:SetScript("OnLeave", K.hideTip)
	card.icons[k] = i
	return i
end

-- Is the card up?
function LC.shown()
	return card ~= nil and card:IsShown() and NakisRoadWindow ~= nil and NakisRoadWindow:IsShown() and true or false   -- and the main card with it
end

function LC.hide()
	held = nil
	if card then card:Hide() end
end

-- Draws the card for `info` and shows it above the main card. Returns true when it showed.
function LC.show(info)
	local win = NakisRoadWindow
	if not (info and win and win:IsShown()) then return false end
	if inCombat() then held = { info = info, at = now() } return false end
	if NakisRoadLookupSlip and NakisRoadLookupSlip:IsShown() then return false end      -- you are busy looking something up
	if not card then build() end
	held = nil
	LC.current = info
	local w = win:GetWidth() or 300
	local skin = S.paint(card, w, 70)
	local title, money, good, who = LC.words(info, skin)
	card.title:SetText(title)
	local face = K.typeOf("title", skin)
	K.setFont(card.title, face[1], K.sizeOf(face[2]))
	if (card.title:GetStringWidth() or 0) > w - 2 * S.PAD then K.shrink(card.title, w - 2 * S.PAD, { "title", "head", "body" }) end
	-- the icons, one row
	local n = math.min(#info.spells, LC.ICONS)
	local gap = n > 6 and 6 or LC.GAP
	local size = math.min(LC.ICON, math.floor((w - 2 * S.PAD - (n - 1) * gap) / math.max(1, n)))
	local y = S.under(card) + 12
	for k = 1, math.max(n, #card.icons) do
		local i = k <= n and icon(k) or card.icons[k]
		local r = k <= n and info.spells[k] or nil
		i.row = r
		i:SetShown(r and true or false)
		if r then
			i:SetSize(size, size)
			i:set(texture(r[2]), nil, skin)
			i:ClearAllPoints()
			i:SetPoint("TOPLEFT", S.PAD + (k - 1) * (size + gap), -y)
		end
	end
	-- one spell: its icon sits beside the lines, not alone on a row of its own
	local side = n == 1
	local x, lh = S.PAD + (side and size + 12 or 0), math.ceil(K.lineH(card.who))
	card.money:SetText(money or "")
	card.who:SetText(who)
	for _, t in ipairs({ card.money, card.who }) do t:ClearAllPoints() t:SetPoint("RIGHT", -S.PAD, 0) t:SetWidth(w - S.PAD - x) end
	local mh = money and math.max(lh, math.ceil(card.money:GetStringHeight() or 0)) + 2 or 0      -- (coins and "you have" can take a second line)
	local at = side and y + math.max(0, math.floor((size - lh - mh) / 2)) or y + size + 12
	card.money:SetPoint("TOPLEFT", x, -at)
	card.who:SetPoint("TOPLEFT", x, -(at + mh))
	K.ink(card.money, good and skin.good or skin.sub)
	K.ink(card.who, skin.sub)
	-- at the foot: the way there, and the quiet word at the right
	card.lead:style() card.later:style(skin)
	card.lead:SetShown(info.trainer and not info.near and NR.arrow and NR.arrow.detour and true or false)
	local wordsH = (card.who:GetStringHeight() or lh) + mh
	local foot = side and math.max(y + size, at + wordsH) or at + wordsH
	local tall = math.floor(foot + 18 + K.PRIMARY_H + S.PAD + 0.5)
	card:SetHeight(tall)
	S.above(card, win, tall)
	-- one slip at a time: the newest one shows
	local slip = NakisRoadSlip
	if slip and slip.IsShown and slip:IsShown() then slip:Hide() end
	local plate = NR.companion and NR.companion.plate
	if plate then plate:Hide() end
	card:SetAlpha(1)
	card:Show()
	if not NR.opt("quiet") then card.arrive() end             -- Quiet keeps it still
	seq = seq + 1
	local mine = seq
	C_Timer.After(LC.SHOW, function() if seq == mine and card then card:Hide() end end)
	return true
end

-- "Take me there": the arrow to your trainer, the card put away.
local trip
function LC.lead()
	local info = LC.current
	local t = info and info.trainer
	local A = NR.arrow
	if t and A and A.detour then
		A.detour({ t[4], t[5], t[6] }, t[2])
		trip = A.trip
	end
	LC.hide()
end
function LC.leading() return trip ~= nil and NR.arrow and NR.arrow.trip == trip end

-- A level reached: its card, once the game has settled (Train.lua reads the spells first).
-- NakisEmber/Polish.lua catches the level-up and calls this.
function LC.ding(level)
	level = tonumber(level)
	if not level then return false end
	if NR.train and NR.train.forget then NR.train.forget() end
	return LC.show(LC.info(level))
end
-- a fight starts: the card goes (it comes back once if the fight was what held a new one)
NR.on("PLAYER_REGEN_DISABLED", function()
	if card and card:IsShown() then card:Hide() end
end)
NR.on("PLAYER_REGEN_ENABLED", function()
	local h = held
	if not h then return end
	held = nil
	if now() - h.at <= LC.WAIT then
		C_Timer.After(1, function() if not inCombat() then LC.show(LC.info(h.info.level)) end end)
	end
end)
-- at the trainer: the arrow goes back to the route
NR.on("TRAINER_SHOW", function()
	if LC.leading() then NR.arrow.detour(nil) end
	trip = nil
	if card and card:IsShown() then card:Hide() end
end)
NR.onSkin(function() if card then card:Hide() end end)

-- Another slip coming up puts this card away (one at a time).
if NR.pull and NR.pull.slip then
	local slip = NR.pull.slip
	NR.pull.slip = function(...)
		local said = slip(...)
		if said and NakisRoadSlip and NakisRoadSlip:IsShown() and card and card:IsShown() then card:Hide() end
		return said
	end
	local height = NR.pull.slipHeight
	NR.pull.slipHeight = function()
		if card and card:IsShown() then return (card:GetHeight() or 0) + 18 end
		return height and height() or 0
	end
end
