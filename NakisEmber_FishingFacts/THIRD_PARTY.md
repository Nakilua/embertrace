# Third-party material in the NakisEmber_FishingFacts folder

The full list, with licences, is in THIRD_PARTY.md of the NakisEmber_QuestDB folder. In this folder:

- `Data/*.lua`: every catch, every water and pool, and the tackle, made by `route/build_fishing.py` from what
  `route/fishing_catches.py`, `fishing_waters.py`, `fishing_places.py`, `fishing_pools.py` and `fishing_tackle.py`
  worked out:
  - What players caught and where they stood, what vendors and trainers have, which pools the live game has: Data from
    Efficient Games (https://efficient.games), licensed under CC BY 4.0 (EG Link). Changed: grouped, combined with the
    rest, rounded. Efficient Games does not endorse this addon.
  - Catches, hours, seasons, the contest and shops of Forever: AllTheThings (MIT).
  - Catches seen in the bobber by players in Forever: QuestieDB's Forever traces by the Questie team (GPL-3).
  - The original game's fishing lists, pools, vendors and quests: cMaNGOS classic-db (GPL-3), marked as the original
    game's wherever Forever was seen to differ. How a skill rises and how often a fish gets away: rules read in cMaNGOS'
    mangos-classic (GPL-2) and written anew, none of its code is here.
  - Pools, water, drop rates, and the shops and spots its players' games saw: forever-db (GPL-3). Pools and where a part of a zone lies: pfQuest (MIT), whose lists
    come from VMaNGOS (GPL-2 or later).
  - Where you can swim and stand: Shortest Path Forever's walking maps (GPL-3).
  - What a dish does and where its recipe comes from:
    LibForeverProfessions by Danpiel (https://github.com/Danpiel/foreverdata, MIT). Data: Danpiel's LibForeverLoot, LibForeverFactions, LibForeverProfessions and LibForeverQuests (MIT), built from World of Warcraft: Forever's game data (names and game content (c) Blizzard Entertainment), EG Link data by Efficient Games (https://efficient.games, CC BY 4.0, changed: combined, filtered, rounded) and AllTheThings (MIT).
  - Names, prices, stacks, skills and areas: the game client's own tables, by way of wago.tools. The game's content
    stays Blizzard Entertainment's.
