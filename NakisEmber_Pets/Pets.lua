-- Embertrace Pets (loaded on demand): who sleeps on the top right corner of your card. Loaded with the first pet you wear
-- or look at on the Rewards page (E.pet in Embers.lua), never at login without one.
--   Art/stills   the first picture of each, 4 across and 2 down: the shelf shows these, and a pet that holds still
--   Art/<key>    one breath of one pet, 64 pictures, 8 across and 8 down, which the game leafs through by itself.
--                Asked for only once that pet breathes, and let go when it leaves
-- A pet that comes with a gift brings both of its own: <art>, and <art>-still.
-- Which pets there are, in which order, and how far each lies in over the card: E.DATA in Embers.lua.

local NR = _G.EmbertracePetsHost
if not (NR and NR.embers) then return end
local K, E = NR.kit, NR.embers
local ART = "Interface\\AddOns\\NakisEmber_Pets\\Art\\"
local COLS, ROWS, BREATH = 8, 8, 5
local SIDE, LEFT, UP = 115, 91, 50          -- how big a picture is on the card, in its units, and where it begins from the card's top right corner
local TAIL, GIVE = 22, 12                   -- how far a tail hangs past the card, and how far a pet moves in for it at the edge of the screen

-- A tab never lies under a pet: the row along the card's top ends before its nose, and gives up names as on a narrow card.
local free
local function room(by)
	local T = NR.tabs
	if not (T and T.B and T.B.END and T.draw) then return end
	free = free or T.B.END
	local want = by or free
	if T.B.END == want then return end
	T.B.END = want
	if NakisRoadWindow then T.draw(NakisRoadWindow) end
end

local function show(b, moving)
	b.moving = moving
	b.live:SetAlpha(moving and b.pet and 1 or 0)
	b.still:SetAlpha(b.pet and not moving and 1 or 0)
end
-- On your own card: a little further in, where the screen ends right beside it.
local function place(b)
	local z, inward = b.z, 0
	if b.home then
		local over = b.over
		local right, w = over:GetRight(), UIParent:GetWidth()
		if type(right) == "number" and type(w) == "number" and w > 0 then
			local past = right + TAIL * z - w * UIParent:GetEffectiveScale() / over:GetEffectiveScale()
			if past > 0 then
				local px = K.px(over)
				inward = math.ceil(math.min(past, GIVE * z) / px) * px
			end
		end
	end
	b.still:ClearAllPoints() b.still:SetPoint("TOPLEFT", b.card, "TOPRIGHT", -LEFT * z - inward, UP * z)
end
-- It breathes only while it is seen, with motion on and Quiet off. `still` and `live` change places once the game holds
-- the whole sheet, so the sheet itself never shows, and a slow computer shows the sleeping pet until then, not a gap.
local function wake(b, on)
	local g = b.breath
	if not (g and on and b.pet and not b.held) then
		if g then g:Stop() end
		return show(b, false)
	end
	if g:IsPlaying() then return end
	show(b, false)
	if b.sheet ~= b.pet.key then b.sheet = b.pet.key b.live:SetTexture(b.pet.art or ART .. b.sheet) end
	g:Play()
	local key, tries = b.sheet, 0
	local function swap()
		if b.sheet ~= key or not (b.pet and g:IsPlaying()) or b.moving then return end
		tries = tries + 1
		if tries > 1 and not (b.live.IsObjectLoaded and not b.live:IsObjectLoaded()) then return show(b, true) end
		if tries < 60 then C_Timer.After(tries == 1 and 0 or 0.1, swap) end
	end
	swap()
end
local function build(over, card)
	local b = { over = over, card = card, home = over == rawget(NakisRoadWindow or {}, "emberOver") }
	rawset(over, "pet", b)
	b.still, b.live = over:CreateTexture(nil, "OVERLAY", nil, 6), over:CreateTexture(nil, "OVERLAY", nil, 6)
	b.live:SetAllPoints(b.still)
	b.breath = K.anim(b.live, function(g)          -- (no SetTexCoord on `live`: the pictures may be cut out of whatever part of the sheet is set)
		g:SetLooping("REPEAT")
		local leaf = g:CreateAnimation("FlipBook")
		leaf:SetFlipBookRows(ROWS) leaf:SetFlipBookColumns(COLS) leaf:SetFlipBookFrames(ROWS * COLS) leaf:SetDuration(BREATH)
	end)
	if b.breath then b.breath:SetScript("OnStop", function() show(b, false) end) end
	b.ask = K.alive(over, function(on) wake(b, on) end)
	if b.home then          -- (the card was dragged or resized)
		local function again() if b.pet then place(b) end end
		if NR.window and NR.window.onMoved then NR.window.onMoved(again) end
		if K.onRefit then K.onRefit(again) end
	end
	return b
end

-- Lays a pet on a card's corner, or takes it off (pet nil). `over` holds it, `card` is what it lies on, `z` one unit of the
-- card on the screen. `held`: it holds still, as on a shelf.
function E.petOn(over, card, pet, z, held)
	local b = rawget(over, "pet")
	if not b then
		if not pet then return end
		b = build(over, card)
	end
	if b.pet ~= pet and b.breath then b.breath:Stop() end
	b.pet, b.held = pet, held
	if b.sheet and (not pet or b.sheet ~= pet.key) then b.sheet = nil b.live:SetTexture(nil) end          -- (16 MB: let go with its pet)
	if b.home then room(pet and math.ceil(pet.n * z) or nil) end
	if pet then
		b.z = z
		b.still:SetTexture(pet.art and pet.art .. "-still" or ART .. "stills")
		local i = (pet.at or 1) - 1
		if pet.art then b.still:SetTexCoord(0, 1, 0, 1)
		else b.still:SetTexCoord(i % 4 / 4, (i % 4 + 1) / 4, math.floor(i / 4) / 2, (math.floor(i / 4) + 1) / 2) end
		b.still:SetSize(SIDE * z, SIDE * z)
		place(b)
	end
	show(b, b.moving and pet and b.breath and b.breath:IsPlaying() and true or false)
	b.ask()
end
