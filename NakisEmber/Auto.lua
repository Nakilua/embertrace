-- Embertrace: picks up and hands in quests for you.
--   * Only quests on the route you are following are picked up.
--   * Hand-ins stop the moment there is a reward to choose: that choice is yours.
--   * A hand-in that costs gold is yours to click, and so is one you never took as a quest and that eats your items.
--   * Hold Shift while talking to someone and it does nothing at all.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local A = {}
NR.auto = A

local onRoute = {}   -- [questId] = true for the route in use
local routeSeen

local function wanted(q)
	if NR.atSixty then return NR.sixty.wants(q) end
	if G.route ~= routeSeen then
		routeSeen, onRoute = G.route, {}
		for _, s in ipairs(G.route and G.route.steps or {}) do
			if s.q then onRoute[s.q] = true end
		end
	end
	return q and onRoute[q]
end
A.wanted = wanted

local function off(key) return IsShiftKeyDown() or not NR.opt(key) end
-- A groupmate on this quest isn't done yet: wait for them (Group.lua; you can still click)
-- It takes your gold: that is your click, never ours
local function costs() return GetQuestMoneyToGet and (GetQuestMoneyToGet() or 0) > 0 or false end
-- Bandages for the faction, cloth for the city: a hand-in you never took as a quest, that eats things out of your bags.
-- Unless the guide asks for it, and it asks once, that is your click too.
local function yours(q)
	local on = C_QuestLog and C_QuestLog.IsOnQuest
	if not (q and on) or on(q) then return true end
	return wanted(q) and not (G.handedIn and G.handedIn(q)) or false
end
local function gives()
	return GetNumQuestItems and (GetNumQuestItems() or 0) > 0 and not yours(GetQuestID and GetQuestID()) or false
end
local function held() return costs() or NR.group and NR.group.hold(GetQuestID and GetQuestID()) end

local function told()      -- the first time ever: it closes the window before you could read it
	if NakisRoadSettings.saidAuto then return end
	NakisRoadSettings.saidAuto = true
	NR.say("I pick up and hand in quests for you, so their window closes by itself. Want to read a quest first? Hold Shift while you talk to someone. You can also switch this off in Settings.")
end

NR.on("QUEST_DETAIL", function()
	if off("autoAccept") then return end
	local q = GetQuestID and GetQuestID()
	if wanted(q) and not G.paceCut(q) then      -- your pace leaves some out
		AcceptQuest()
		told()
	end
end)

NR.on("QUEST_PROGRESS", function()
	if off("autoTurnIn") or held() or gives() then return end
	if IsQuestCompletable() then CompleteQuest() told() end
end)

NR.on("QUEST_COMPLETE", function()
	if off("autoTurnIn") or held() then return end
	local choices = GetNumQuestChoices() or 0
	if choices <= 1 then GetQuestReward(choices) told() end   -- 0 or 1: nothing to choose
end)

-- "Hand in now" on the party card: the quest window is open on q and only waited for a
-- friend. Does what the window's own events would have done.
function A.handInNow(q)
	if not q or off("autoTurnIn") or not (GetQuestID and GetQuestID() == q) then return false end
	if QuestFrame and QuestFrame.IsShown and not QuestFrame:IsShown() then return false end
	if QuestFrameRewardPanel and QuestFrameRewardPanel.IsShown and QuestFrameRewardPanel:IsShown() then
		local choices = GetNumQuestChoices and GetNumQuestChoices() or 0
		if choices <= 1 then GetQuestReward(choices) return true end
		return false
	end
	if IsQuestCompletable and IsQuestCompletable() then CompleteQuest() return true end
	return false
end

-- Talking to someone with several things to say: open the quest we want.
NR.on("GOSSIP_SHOW", function()
	local GI = C_GossipInfo
	if not GI then return end
	if not off("autoTurnIn") then
		for _, a in ipairs(GI.GetActiveQuests and GI.GetActiveQuests() or {}) do
			if a.isComplete and yours(a.questID) then return GI.SelectActiveQuest(a.questID) end
		end
	end
	if not off("autoAccept") then
		for _, a in ipairs(GI.GetAvailableQuests and GI.GetAvailableQuests() or {}) do
			if wanted(a.questID) and not G.paceCut(a.questID) then return GI.SelectAvailableQuest(a.questID) end
		end
	end
end)

NR.on("QUEST_GREETING", function()
	if not off("autoTurnIn") and GetNumActiveQuests and GetActiveQuestID then
		for i = 1, GetNumActiveQuests() do
			local _, complete = GetActiveTitle(i)
			if complete and yours(GetActiveQuestID(i)) then return SelectActiveQuest(i) end      -- (any other waits for you: opening it would only keep you from these)
		end
	end
	if not off("autoAccept") and GetNumAvailableQuests and GetAvailableQuestInfo then
		for i = 1, GetNumAvailableQuests() do
			local q = select(5, GetAvailableQuestInfo(i))
			if wanted(q) and not G.paceCut(q) then return SelectAvailableQuest(i) end
		end
	end
end)

-- Keybinding entry points (Bindings.xml)
function NakisRoad_Next() NR.window.skipStep() end
function NakisRoad_Back() NR.window.unskipStep() end
function NakisRoad_Config() NR.config() end
