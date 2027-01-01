# Data sources in this folder

`Facts.lua` is made by `route/build_tips.py`. It says in one short line what our Farming and Professions data already
hold, so its sources are theirs, with their licences in full in THIRD_PARTY.md of the NakisEmber_Farm, NakisEmber_Pages,
NakisEmber_Trades and NakisEmber_QuestDB folders:

- cMaNGOS classic-db (https://github.com/cmangos/classic-db), GPL-3.0, Copyright (c) the cMaNGOS project and its
  contributors: what mobs drop and how often, who sells what, chests, and which creatures can be skinned.
- pfQuest (https://github.com/shagu/pfQuest), MIT, Copyright (c) 2017-2021 Eric Mauser (Shagu): drops, levels and places.
- TinyDB, copyright (c) 2026 Tiny Elf, GPL-3.0-or-later (its recorded data included).
- Drop Tables: "Forever Drop Tables contributors, https://github.com/valcheffnet/DropTables", CC BY-SA 4.0, used under
  GPL-3.0, which that licence allows. Changed: counts became chances. They include counts from Blackthornes Farmer
  (MIT, Copyright (c) 2026 Blackthornes; full text in THIRD_PARTY.md of NakisEmber_QuestDB), Efficient Games (CC BY
  4.0) and "Data from Everloot (https://everloot.app), CC BY-SA 4.0".
- AllTheThings (https://github.com/ATTWoWAddon/AllTheThings), MIT, Copyright (c) 2026 AllTheThings WoW Addon.
- forever-db (https://github.com/foreverfraddons/forever-db), GPL-3.0: names.
- EG Link: data from Efficient Games (https://efficient.games), CC BY 4.0. Changed: combined, filtered, rounded.
- LibForeverProfessions by Danpiel (https://github.com/Danpiel/foreverdata), MIT: which crafts take an item.
- Names of places: the game client's own terrain and tables (through wago.tools; (c) Blizzard Entertainment).

What is filtered out of these sources, and how, stands in THIRD_PARTY.md of the NakisEmber_QuestDB folder. The code in
this folder is GPL-3.0 (LICENSE.txt).
