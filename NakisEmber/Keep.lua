-- Keep.lua: items the road still needs are never sold by the addon, and say so wherever
-- you might lose them: on their tooltip (QuestTips.lua words it, red at a vendor) and when you go
-- to delete one.
-- Also the countdown for timed quests, shown on the card.
local _, NR = ...
if NR.twin then return end
local G = NR.guide
local K = {}
NR.keep = K

local need   -- [item id] = why, built when first asked and dropped when quests or bags change
local needQ  -- [item id] = the quest that wants it

-- [quest] = { item ids it asks you to bring } (Data/QuestNeeds.lua, our own quest data). The packed
-- string stays as it is and a quest is looked up in it when asked, kept only for quests the road
-- asks about: unpacking all 1,100 at login held about 100 KB for nothing
--
local brings, NONE = {}, {}
local function bringsOf(q)
	if not q then return nil end
	local t = brings[q]
	if t == nil then
		local list = (NR.questNeeds or ""):match(";" .. q .. ":([%d,]+)")
		if list then
			t = {}
			for id in list:gmatch("%d+") do t[#t + 1] = tonumber(id) end
		else
			t = NONE
		end
		brings[q] = t
	end
	return t ~= NONE and t or nil
end
K.bringsOf = bringsOf
-- ... and for a whole route at once, one reading of that string in place of one a quest
local filled
local function fill(route)
	filled = route
	local open = {}
	for _, s in ipairs(route.steps) do if s.q and brings[s.q] == nil then open[s.q] = true end end
	for q, list in (NR.questNeeds or ""):gmatch(";(%d+):([%d,]+)") do
		q = tonumber(q)
		if open[q] then
			local t = {}
			for id in list:gmatch("%d+") do t[#t + 1] = tonumber(id) end
			brings[q], open[q] = t, nil
		end
	end
	for q in pairs(open) do brings[q] = NONE end
end

-- What the road still wants from your bags: items that start a quest you haven't picked up,
-- items a hand-in takes, and reagents for the next batch of crafting.
function K.build()
	need, needQ = {}, {}
	local function want(id, q, words)
		if not need[id] then need[id], needQ[id] = words, q end
	end
	local route = G.route
	if route then
		if filled ~= route then fill(route) end
		for i, s in ipairs(route.steps) do
			-- (most steps want nothing from your bags: asked first, it is the cheaper question)
			if s.q and (s.use or s.items or bringsOf(s.q)) and G.todo(i) then
				if s.k == "accept" and s.use then want(s.use, s.q, "starts " .. G.titleOf(s)) end
				for _, it in ipairs(s.items or {}) do
					if not need[it[1]] then want(it[1], s.q, "for " .. (G.titleOf(s):match("^(.-):") or G.titleOf(s))) end
				end
				-- what a quest still ahead on the road asks you to bring (meat, hooves, feathers...)
				if s.k == "accept" or s.k == "do" or s.k == "turnin" then
					for _, id in ipairs(bringsOf(s.q) or {}) do
						if not need[id] then
							local title = G.titleOf(s)
							want(id, s.q, "for " .. (title:match("^(.-):") or title:match("^Accept (.+) from ") or title:match("^Turn in (.+) to ") or title))
						end
					end
				end
			end
		end
	end
	local P = NR.prof
	for item in pairs(P and P.wanted or {}) do need[item] = need[item] or "for your next crafts" end
	local U = NR.guild
	if U and U.track and U.track.keeps then U.track.keeps(function(item, words) need[item] = need[item] or words end) end
	return need
end

-- Why the road needs this item (a link or an id), or nil.
function K.why(item)
	if type(item) == "string" then item = tonumber(item:match("item:(%d+)")) end
	if not item then return nil end
	return (need or K.build())[item]
end
-- The quest on the route behind K.why, or nil (reagents for your crafts have none).
function K.quest(id)
	if not need then K.build() end
	return needQ[id]
end

local function forget() need = nil end
K.forget = forget
NR.onBatch("quests", forget)
NR.onBatch("bags", forget)
G.follow(forget, true)

-- The game asks before deleting anything worth keeping; for a road item we speak up too.
NR.on("DELETE_ITEM_CONFIRM", function()
	local kind, id = GetCursorInfo and GetCursorInfo()
	local why = kind == "item" and K.why(id)
	if why then
		NR.say(("careful: the route still needs that item, it's %s."):format(why))
		if NR.opt("sound") and PlaySound then PlaySound(SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959, "SFX") end
	end
end)

-- The timers running on your quests, as the game lists them: { { questID =, questTimer = seconds left }, ... }.
local NO_TIMERS = {}
local function timers()
	local f = C_QuestLog and C_QuestLog.GetQuestTimers
	return f and f() or NO_TIMERS
end
-- Timed quests: seconds left on the quest, or nil.
function K.timeLeft(q)
	if not q then return nil end
	for _, t in ipairs(timers()) do
		if t.questID == q then return t.questTimer end
	end
end

function K.clock(seconds)
	seconds = math.max(0, math.floor(seconds))
	return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end

-- While any quest in the log is on a timer, the card redraws once a second; otherwise nothing runs.
local ticking = false
local function tick()
	if #timers() == 0 then ticking = false return end
	local step = G.current()
	if step and step.q and K.timeLeft(step.q) and NR.window and NR.window.draw then NR.window.draw() end
	C_Timer.After(1, tick)
end
NR.onBatch("quests", function()
	if not ticking and #timers() > 0 then
		ticking = true
		C_Timer.After(1, tick)
	end
end)
