# Data sources in this folder

Services.lua is made by route/build_services.py from questdb's own data (GPL-3.0):
- where vendors stand (questdb/data/npcs.json, from EG Link (CC BY 4.0, data
  from Efficient Games, https://efficient.games) and QuestieDB's traces), and
  where mailboxes stand (questdb/data/objects.json).

DungeonRun.lua is made by questdb/tools/build_dungeon_run.py from:
- forever-db (https://github.com/foreverfraddons/forever-db), GPL v3: the
  hostile mobs inside each dungeon with their levels and ranks, and each
  dungeon quest's reward items. The full list, with licences, is in
  THIRD_PARTY.md of the NakisEmber_QuestDB folder.

ProfParts.lua (where to get every part a recipe takes) is made by route/build_places.py from:
- FarmDrops.lua, our own build: its sources are in THIRD_PARTY.md of the
  NakisEmber_Farm folder.
- cMaNGOS classic-db (https://github.com/cmangos/classic-db), GPL-3.0 licence,
  Copyright (c) the cMaNGOS project and its contributors: who sells and what is
  skinned, fished or disenchanted, and which part of a zone herbs and veins
  grow in (names only).
- EG Link's vendor windows (CC BY 4.0, data from Efficient Games,
  https://efficient.games; changed: combined, filtered): who sells a part.
- questdb's own people and places (GPL-3.0; see NakisEmber_QuestDB).
- the names of places, read from the game client's own terrain and tables
  (through wago.tools; (c) Blizzard Entertainment).
The same place names are in Data/ProfTrainers.lua and in NakisEmber_Trades.
