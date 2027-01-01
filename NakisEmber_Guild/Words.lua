-- Words.lua: the stories on the notes. A guildmate only picks what they need and a price: a story is there already, so
-- a note reads like a quest and nobody has to be a writer. Each one is ours, told by whoever pins it.
--
-- A story: { number, for what, name, story, quote }
--   number     travels between guildmates in place of the words, so it NEVER changes and is never given out twice
--   for what   herb, ore, cloth, leather, food (what goes into the pot), meal (what is ready on the plate or in the mug),
--              drink (potions and such), any: things to bring. "any" and "make" stand in for every other thing, so they name none.
--              bag, worn, weapon, brew (potions and food), make: things to make
--              dungeon, quest, place, help: a hand
--              hunt: an enemy player
--   story      {what} becomes "20 Peacebloom", {place} the dungeon, quest or place, {name} the first name of who is hunted
--   quote      its short self on the board: two short lines there, never more than 46 letters
local NR = _G.EmbertraceGuildHost
if not NR then return end
local U = NR.guild
local W = {}
U.words = W

local ALL = {
	-- ------------------------------------------------------------ bring me
	{ 1, "herb", "The Bare Shelf", "The potion shelf is bare again, and I have a long way to go. Bring me {what} before the week is out.", "The potion shelf is bare again." },
	{ 2, "herb", "Something for the Pot", "I have the pot, the fire and the patience. I am only missing what goes in. {what}, and I can start tonight.", "I have the pot, the fire and the patience." },
	{ 3, "herb", "One More Batch", "Every batch I brew walks out the door with somebody. {what} will fill the shelf again. For an evening, at least.", "Every batch I brew walks out the door." },
	{ 4, "herb", "Wet Boots", "I spent the morning picking herbs and came home with wet boots and one leaf. You have a better eye. Bring me {what}.", "I came home with wet boots and one leaf." },
	{ 5, "herb", "Dried and Tied", "They hang by the fire for a week, then the whole hall smells of summer. I need {what} to fill the beam.", "Then the whole hall smells of summer." },
	{ 10, "ore", "A Bored Hammer", "The forge is warm and my hammer is bored. {what} would keep us both busy.", "My hammer is bored." },
	{ 11, "ore", "Not Quite Enough", "The smith counted what I brought. It did not take long. {what}, and nobody will need to count twice.", "The smith counted mine. It did not take long." },
	{ 12, "ore", "Before the Fire Goes Out", "I lit the forge first and looked in the chest second. That was the wrong order. Bring me {what} while it is still hot.", "I lit the forge before I looked in the chest." },
	{ 13, "ore", "Heavy Pockets", "My pick broke, my back agrees with it, and I am still short. Carry {what} up to the hall and I will carry the cost.", "My pick broke, and my back agrees with it." },
	{ 14, "ore", "What the Anvil Wants", "It has been a quiet week at the anvil, and I do not trust quiet. {what} should wake it up.", "I do not trust a quiet anvil." },
	{ 20, "cloth", "Every Last Strip", "Last time we bled through every bandage we had. {what} will keep us standing.", "Last time we bled through every bandage." },
	{ 21, "cloth", "Short a Sleeve", "I cut the cloth once and measured it twice. It should have been the other way around. {what} will save the robe.", "I cut the cloth before I measured it." },
	{ 22, "cloth", "Needle and Nothing", "Needle, thread, a good chair by the fire. All I am missing is cloth. Bring me {what} and leave the rest to me.", "Needle, thread, and nothing to sew." },
	{ 23, "cloth", "The Rag Box", "The rag box in the corner is empty, and somebody always comes home bleeding. {what} would fill it.", "Somebody always comes home bleeding." },
	{ 30, "leather", "Thin Soles", "I can feel every stone between here and the next inn. {what}, and I can have a pair of boots again.", "I can feel every stone on the way." },
	{ 31, "leather", "Straps and Buckles", "I have a box of buckles and nothing to buckle. {what} would put them to work.", "I have the buckles. I need the straps." },
	{ 32, "leather", "The Tanning Rack", "The rack has stood empty since the rain. Bring me {what}, and I promise to keep the smell outside.", "I promise to keep the smell outside." },
	{ 33, "leather", "Worn Through", "My armor has more holes than armor. {what} would turn that around.", "My armor has more holes than armor." },
	{ 40, "food", "Supper for Six", "Six of us at the table, one onion, and a long night ahead. Bring me {what} and there is a bowl for you too.", "Six at the table, and one onion." },
	{ 41, "food", "The Good Kettle", "I got the good kettle back from whoever borrowed it. Now I need something to put in it. {what} would do nicely.", "The good kettle is back. It is empty." },
	{ 42, "food", "Eat Before You Go", "Nobody should walk into a dungeon hungry. {what}, and I will cook for everyone who asks.", "Nobody should walk in there hungry." },
	{ 43, "food", "The Recipe Says", "The recipe says a handful. It does not say how big a hand. I think {what} should be safe.", "The recipe says a handful." },
	{ 44, "meal", "An Empty Table", "The table is set, and everybody is sitting at it already. Somebody forgot the rest. Bring me {what}, and walk fast.", "The table is set. That is all of it." },
	{ 45, "meal", "Not My Own Cooking", "I cooked for the guild once. Everybody was very kind about it. This time I am asking for {what}.", "I cooked once. Everybody was kind about it." },
	{ 46, "meal", "No Inn for Miles", "Where I am going there is no inn, and nobody to ask for supper. {what} would see me through.", "There is no inn where I am going." },
	{ 47, "meal", "Some for Later", "I meant to save some for later. Then it was later, and there was none. Bring me {what}, and I will try again.", "I meant to save some for later." },
	{ 50, "drink", "One Bad Fall", "I packed my potions and climbed a ladder. The ladder let me down, and the potions did not survive it. I need {what}.", "Mine all broke in one fall." },
	{ 51, "drink", "Just in Case", "I never need them until I have none. Bring me {what}, and I will most likely never need them again.", "I never need them until I have none." },
	{ 52, "drink", "Last One in the Bag", "I drank the last one to win a bet. I won. Now I need {what}.", "I drank the last one to win a bet." },
	{ 53, "drink", "The Long Evening", "We are going in deep, and we are not coming out early. {what} would help us come out at all.", "We are not coming out early." },
	{ 60, "any", "A Small Favor", "It is a small thing, and I have put it off all week. Bring me {what}, and I will stop talking about it.", "I have put it off all week." },
	{ 61, "any", "The Other Side of the Map", "Everything I need is always on the other side of the map. If you are over there, bring me {what}.", "It is always on the other side of the map." },
	{ 62, "any", "Not in My Bags", "I turned out every bag I own. I found a fork and somebody's letter, but not {what}. Can you help?", "I found a fork and somebody's letter." },
	{ 63, "any", "Count It Twice", "I was sure I had enough. Then I counted. {what} would put it right.", "I was sure I had enough. Then I counted." },
	{ 64, "any", "While You Are Out", "If you are going out anyway, keep your eyes open for me. {what} would make my week.", "If you are going out anyway, think of me." },
	{ 65, "any", "A List of One", "I made a list of everything I still need. It has one line on it, and the line says {what}.", "My list has one line on it." },
	-- ------------------------------------------------------------ make me
	{ 100, "bag", "One Pocket Too Few", "Everything I own is in one pocket, and the pocket has a hole in it. {what} would change my life. I will even stop jingling.", "Everything I own is in one pocket." },
	{ 101, "bag", "Room for One More", "My bags are full, and I still want to pick things up. {what}, please, before I have to leave the good stuff lying there.", "My bags are full. I am not done." },
	{ 102, "bag", "Steady Hands", "You have steady hands and a needle. I have neither, and it shows. Would you sew {what} for me?", "You have steady hands and a needle." },
	{ 110, "worn", "Something Warmer", "I have worn the same thing since the first day, and people have started to notice. Could you make {what} for me?", "People have started to notice." },
	{ 111, "worn", "A Proper Fit", "The last one I bought was made for somebody else. You can tell from across the hall. {what} from your hands would fit.", "The last one was made for somebody else." },
	{ 112, "worn", "First in, First Hit", "I am usually the first one in and the first one hit. With {what}, I would at least look good on the way down.", "First one in, first one hit." },
	{ 120, "weapon", "Balance", "It should sit in the hand like it grew there. Mine sits like a table leg. Would you make {what} for me?", "Mine sits in the hand like a table leg." },
	{ 121, "weapon", "The Old One Bent", "The old one bent. I would rather not say on what. Please make {what} for me, and make it straight.", "The old one bent. Do not ask." },
	{ 122, "weapon", "A Name for It Already", "I have a name picked out for it already. All it needs is somebody to make it. {what}, if you would.", "I have already picked a name for it." },
	{ 130, "brew", "Your Secret", "Whatever you put in yours, it works. I will not ask. Would you make {what} for me?", "Whatever you put in it, it works." },
	{ 131, "brew", "Mine Was Green", "I tried to make it myself. It was not supposed to be green. {what}, from somebody who knows how?", "Mine was not supposed to be green." },
	{ 140, "make", "Better Hands Than Mine", "I read how it is made, and then I read it again. This wants better hands than mine. Would you make {what} for me?", "This wants better hands than mine." },
	{ 141, "make", "Two Left Hands", "I have two left hands, and both are holding the wrong end. Could you make {what} for me?", "I have two left hands." },
	{ 142, "make", "Made in This House", "I could buy one from a stranger. I would rather say it was made in this hall. {what}, please.", "I want one that was made in this hall." },
	-- ------------------------------------------------------------ help me
	{ 200, "dungeon", "Hold the Map", "Everybody says it is a short one. I went in at noon and came out at supper. Come with me and hold the map.", "They say it is a short one. Not for me." },
	{ 201, "dungeon", "Two Are Better", "I tried it alone. It was short and loud. Come along to {place}, and we will try it properly.", "I tried it alone. It was loud." },
	{ 202, "dungeon", "Bring a Shield", "I know the way in. I only need somebody who stays standing when we get there. {place}, whenever you are ready.", "I need somebody who stays standing." },
	{ 203, "dungeon", "The Door at the End", "I have seen every room in {place} but the last one. I would like to know what is behind that door.", "I have seen every room but the last." },
	{ 210, "quest", "Third Time", "I have tried this one twice. The first time was bad luck. The second time was not. Come and help me with the third.", "I have tried this one twice." },
	{ 211, "quest", "More of Them Than Me", "There are more of them than there are of me. One more of us would settle it.", "There are more of them than of me." },
	{ 212, "quest", "It Says Bring Friends", "I read the small print too late. It says to bring friends. So I am asking my friends.", "It says to bring friends." },
	{ 213, "quest", "Stuck in the Log", "It has been in my log so long that we are on first name terms. Help me say goodbye to it.", "It has lived in my log for weeks." },
	{ 220, "place", "Not Alone", "I have to go to {place}, and I do not want to go alone. I will bring something to eat.", "I do not want to go alone." },
	{ 221, "place", "Walk With Me", "The way to {place} is long, and everything on it bites. Walk with me.", "Everything on the way bites." },
	{ 230, "help", "An Extra Pair of Hands", "This is a job for four hands, and I brought two. Come and lend me yours for a while.", "A job for four hands. I have two." },
	{ 231, "help", "Company", "I could wait until it gets easier. I would rather have company.", "I would rather have company." },
	-- ------------------------------------------------------------ hunts. Only ours, never typed: nobody gets insulted, and nobody is called names
	{ 300, "hunt", "No Peace at the Pond", "I was fishing. I was minding my own business, and so were the fish. Now I want {name} to have a bad day too.", "I was fishing. Then {name} came." },
	{ 301, "hunt", "A Word With {name}", "We met on the road, and I never got a word in. I would like you to do the talking this time.", "{name} never let me get a word in." },
	{ 302, "hunt", "Return the Favor", "I was sitting down to eat when it happened. The bread is still lying there. Go and return the favor.", "{name} came just as I sat down to eat." },
	{ 303, "hunt", "The Long Walk Back", "It is a long walk back from the graveyard, and it gave me time to think. This is what I thought of.", "{name} gave me a long walk back." },
	{ 304, "hunt", "One Wolf to Go", "I had one wolf left. One. Somebody please go and explain that to {name}.", "I had one wolf left. Then came {name}." },
	{ 305, "hunt", "A Quiet Road", "That road used to be quiet. I would like to walk it again without looking over my shoulder.", "It was a quiet road before {name}." },
	{ 306, "hunt", "It Was Well Done", "I will be honest, it was well done. I did not enjoy it, but it was well done. A rematch, please, with you in my place.", "I would like a rematch. With you in it." },
	{ 307, "hunt", "Nothing Personal", "It is nothing personal. They have their banner and we have ours. Go and wave ours.", "Nothing personal. They have their banner." },
	{ 308, "hunt", "More Potions Than Me", "I ran out of potions before {name} did. I hear you carry more than I do.", "{name} had more potions than me." },
	{ 309, "hunt", "A Story for Tonight", "No crowd and no tricks. Just the two of you, a fair fight, and a story for the fire tonight.", "A fair fight, and a story for tonight." },
}
-- In your own words: the note has no name of its own then.
W.OWN = { name = "In Their Own Words", mine = "In Your Own Words", none = "No story. Just an errand.", offer = "A Pair of Hands", blank = "Ask me. I will see what I can do." }

-- ---------------------------------------------------------------- finding one
local by = {}
for _, s in ipairs(ALL) do by[s[1]] = s end
local SPARE = { bag = "make", worn = "make", weapon = "make", brew = "make", dungeon = "help", quest = "help", place = "help",
	herb = "any", ore = "any", cloth = "any", leather = "any", food = "any", meal = "any", drink = "any" }

-- The numbers of the stories that suit `what`, its own first, then the ones that suit everything.
function W.suits(what)
	local out = {}
	for _, s in ipairs(ALL) do if s[2] == what then out[#out + 1] = s[1] end end
	local more = SPARE[what]
	if more then for _, s in ipairs(ALL) do if s[2] == more then out[#out + 1] = s[1] end end end
	return out
end
-- A story by its number: name, story, quote, with what is asked for written in. nil for a number this copy doesn't know
-- (a newer Embertrace wrote it): the note then says what it asks for and nothing more.
function W.story(n, what, place, v)
	local s = by[n]
	if not s then return nil end
	place = place and place:gsub("^The ", "the ")      -- "Come along to the Deadmines"; at the start of a sentence it grows again
	local function fill(t) return (t:gsub("{(%a+)}", function(k) return k == "what" and what or k == "place" and place or k == "name" and (v and v.foe and v.foe.name:match("^%S+") or "my foe") or "" end)) end
	local say = fill(s[4]):gsub("^%l", string.upper):gsub("([%.%?!] )(%l)", function(a, b) return a .. b:upper() end)
	return (fill(s[3]):gsub("my foe", "My Foe")), say, (fill(s[5]):gsub("^%l", string.upper))      -- (once a hunt is over, the name is gone)
end
W.ALL = ALL      -- (tests read it)
