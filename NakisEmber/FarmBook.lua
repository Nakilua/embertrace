-- Embertrace: the "Worth farming" page on the book's rail. Its drawing and what it works out
-- are in NakisEmber_Farm, loaded the first time the page opens, so nothing of it is held until
-- you look (the memory guard). Each part of the page below just hands over to it.

local _, NR = ...
if NR.twin then return end
local B = NR.book
local F = NR.farm

local function page() return F.load() and F.page or nil end
B.add("farm", { label = "Farming", glyph = "coin", title = "Worth farming", name = "EmbertraceFarm", detail = false, folder = "NakisEmber_Farm",
	build = function(p) local s = page() if s then s.build(p) else rawset(p, "bad", "files") end end,
	layout = function(p, w, h) local s = F.page if s and p.tabs then s.layout(p, w, h) end end,
	draw = function(p) local s = F.page if s and p.tabs then s.draw(p) end end,
	opened = function(p) local s = F.page if s then s.opened(p) end end,
	focus = function(p, ...) local s = page() if s then s.focus(p, ...) end end })

-- prices or your farms moved while you look
F.changed = function() if B.isOpen("farm") then B.redraw() end end
