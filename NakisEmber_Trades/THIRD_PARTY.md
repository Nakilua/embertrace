# Third-party material in the NakisEmber_Trades folder

The full list, with licences, is in THIRD_PARTY.md of the NakisEmber_QuestDB folder. In this folder:

- `Prof_*.lua`: every recipe, its skill colours and materials, where it comes from, and our own way from 1 to 300, made by
  `route/build_professions.py`. Recipes, materials and colours: AllTheThings (MIT) and the game client's own tables.
  Which recipes you start with, what trainers ask, and who sells, gives or drops the rest:
  LibForeverProfessions by Danpiel (https://github.com/Danpiel/foreverdata, MIT). Data: Danpiel's LibForeverLoot, LibForeverFactions, LibForeverProfessions and LibForeverQuests (MIT), built from World of Warcraft: Forever's game data (names and game content (c) Blizzard Entertainment), EG Link data by Efficient Games (https://efficient.games, CC BY 4.0, changed: combined, filtered, rounded) and AllTheThings (MIT).
  The skill trainers ask: EG Link (CC BY 4.0, data from Efficient Games, https://efficient.games). Changed: combined,
  filtered, rounded. The order of the steps is our own.

The names of places beside trainers, sellers, quest givers and mobs come from the game client's own terrain and tables
(through wago.tools; (c) Blizzard Entertainment), by questdb/tools/area_grid.py.
Who else sells, teaches, gives or drops a recipe, and which holiday brings them: EG Link's vendor and trainer windows
(CC BY 4.0, data from Efficient Games, https://efficient.games; changed: combined, filtered), AllTheThings (MIT) and
cMaNGOS classic-db (https://github.com/cmangos/classic-db), GPL-3.0, Copyright (c) the cMaNGOS project and its contributors.
