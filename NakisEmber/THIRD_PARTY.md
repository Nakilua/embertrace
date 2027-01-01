# Third-party material in the NakisEmber folder

The full list, with licences, is in THIRD_PARTY.md of the NakisEmber_QuestDB folder. Paths like `route/`, `questdb/` and
`tools/` are the author's workshop, not part of this download. In this folder:

- `Data/Ways.lua`: a table of quest spots that stand under a roof or rock (caves, towers, buildings) and the
  open spots where that cover begins. Made offline by `questdb/tools/build_ways.py` from the walking maps of
  Shortest Path Forever by Cillian Berragan (https://github.com/cjber/shortest-path-forever), GNU GPL v3 or
  later. Only the results are here, none of its maps or code. Used under the GPL v3.
- The folders `NakisEmber_GroundEast` and `NakisEmber_GroundWest`: where you can walk, swim or not go at all, floor by
  floor, and the ways between places, which `Ground.lua` and `Roads.lua` read for the arrow. Made offline by
  `questdb/tools/build_ground.py` from the walking maps of Shortest Path Forever by Cillian Berragan
  (https://github.com/cjber/shortest-path-forever), GNU GPL v3 or later. The terrain is measured again on our own
  coarser grid, none of its code is here. Used under the GPL v3.
- The folders `NakisEmber_InsideEast` and `NakisEmber_InsideWest`, which `NakisEmber_Inside` reads: where one can walk inside every
  cave, house, tower and city, with the stairs, doors and lifts. Worked out by us, offline, with `questdb/tools/inside/`: we measured
  it from the shapes in the game's own files (read through https://wago.tools). Only our own outlines of the floors are here, no
  model, picture or file of the game. Which floor somebody stands on: cMaNGOS classic-db and forever-db (both GPL v3) and our own
  recordings.
- `Data/Winding.lua`: how much each zone's walks wind, measured by `route/build_winding.py` on that ground (so from
  the same walking maps, GPL v3).
- `Data/Rounds.lua`: the roads walking quest mobs follow (`NR.walkRounds` and walker pickups), from the CMaNGOS classic-db waypoint tables (GPL v3).
- `Data/ClassTraining.lua`: which spells a class trainer teaches, their names and ranks, at what level, for how much and
  what they ask for first: EG Link, its records of every build put together, the newest of each spell (CC BY 4.0, data
  from Efficient Games, https://efficient.games). The few spells no player recorded, and where class trainers stand:
  CMaNGOS classic-db (GPL v3) and our own quest data; the class trainer list from Shortest Path Forever's
  Data/Services.lua (GPL v3 or later); race masks, faction groups and which spells the game still has from the game
  client's own tables (wago.tools). Made by route/build_class_training.py.
- `Data/ProfTrainers.lua`: where profession trainers stand, and who trains which profession: the trainer list from
  Shortest Path Forever's Data/Services.lua (GPL v3 or later); places from CMaNGOS classic-db (GPL v3) and our own quest
  data; sides from the game client's own tables (wago.tools). Made by route/build_prof_trainers.py.
- `NakisEmber_Gear/Gear.lua`: the level 60 stat picks lean on the stat weights of the wowsims team's Forever simulator
  (https://github.com/wowsims/forever, MIT), rounded and changed by our own judgement; the agility and intellect
  per 1% crit tables are the game client's own (wago.tools). None of the simulator's code is here.
- `NakisEmber_Sixty/Data.lua`: the Level 60 goals, made by `route/build_sixty.py` from the same quest data. Which boss
  pays a dungeon coin and which hand-ins repeat: AllTheThings' Forever tables (MIT). What a hand-in pays, what the coins
  buy and where they drop: EG Link (CC BY 4.0, data from Efficient Games, https://efficient.games).
- `Smooth.lua`: that the hitch on a shapeshift goes away when two parts of the game's own screen stop listening was found by
  the addon BarStutter Removal. Embertrace quiets the same two parts in a way of its own. Thank you.
- `Art/ember-trail-*.tga`: what grows along your route. The dragon and the paper lantern were painted with an AI, Muse, by Meta, and the
  leaves, flowers, flames and stars with an AI, FLUX.2 [klein] 4B, an open image model by Black Forest Labs under Apache 2.0, all from
  our own descriptions; we cut them out and laid them along the way. The lanterns' band of light, the snowflakes, the burning bark and
  the moon are drawn by us. They are partly AI-made pictures and we say so. Not under the GPL: see LICENSE.txt.
- `Spf.lua`: calls Shortest Path Forever's public addon interface when it is installed; copies nothing.
- `Sounds/buff.ogg` and `lure.ogg`: two real marimba notes from VSCO 2 Community Edition by Versilian Studios (CC0,
  public domain), taken from the npm package `tiny-orchestra` and shaped by `tools/make_sounds.py`.
- `NakisEmber_Routes/Route_*.lua`, `Data/Dungeons.lua` and the others: built from the quest data credited in
  NakisEmber_QuestDB/THIRD_PARTY.md (AllTheThings, pfQuest, forever-db, Polestar's open quest data, Factoruide, EG Link,
  QuestieDB, cMaNGOS and more).

## Questie (GPL-3.0)
The layout of the chat lines for finished objectives and quests (Herald.lua) follows Questie's QuestieAnnounce: what is said and in what order. The words are our own; no strings or code were copied.

The names of places beside trainers, sellers, quest givers and mobs come from the game client's own terrain and tables
(through wago.tools; (c) Blizzard Entertainment), by questdb/tools/area_grid.py.
