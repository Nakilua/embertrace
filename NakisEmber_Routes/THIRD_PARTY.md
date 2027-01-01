# Data sources in this folder

The Route_ files are Embertrace's own leveling guides, planned by route/build_route.py from the quest data
credited below. No other addon's guides or step order are in them.

# Third-party data in questdb

What Embertrace's tables are built from, and on which terms. Whoever ships data built from these sources
keeps this file next to it.

Paths like `questdb/`, `route/` and `tools/` are the author's workshop and are not part of the addon you
download. The scripts that make the tables are in the `source` folder of Embertrace's public GitHub (`tools/` in the
table below is its `questdb/tools/`). The ones that draw our pictures and shape our sounds stay with the author.

The code and the quest data are licensed under the GNU GPL v3 (see the licence file beside this one;
the artwork and the name are not). That is what lets us use forever-db, whose merged data is GPL v3,
and ship pfQuest's VMaNGOS-derived data too.

The build scripts, the database format, our own recordings and our hand corrections are our own work,
apart from what a row below names.

| Source | What we take | Pinned commit | Licence |
|---|---|---|---|
| [AllTheThings](https://github.com/ATTWoWAddon/AllTheThings) | `db/Camelot`, its WoW: Forever database: which quests exist, givers, positions, levels, prerequisites, objectives, profession recipes, flight points. Outside `questdb/data/`: for the Farming page, which creature, object or place it files an item under, and for the fishing pages its catches, hours, seasons, contest and shops | `490cb08547facaa5798e15fb1d709a12cdb56f4b` | MIT |
| [pfQuest](https://github.com/shagu/pfQuest) | `db/` and `db/enUS/` (vanilla 1.12): quest names and text, turn-ins, mob and object spawns, item drops | `104f35678ca39ab1fb78b655f815cc7016f5e0c8` | MIT |
| [forever-db](https://github.com/foreverfraddons/forever-db) | `ForeverDB/` and `ForeverDB_Full/` (2026.12.29.361): only what the two above leave empty, plus Forever's own answer where pfQuest's vanilla data sits on a quest Forever made new: quest levels, names, givers, turn-ins, objectives and their text, chains, exclusive picks, npc, object and item names, map spots, drops, and dungeon spawns (`spw` world spawns read with its `area`, `dng` entrance and `umaa` map tables: a giver who stands inside a dungeon gets that dungeon's entrance as its spot); for the dungeon offer and pages (Data/DungeonRun.lua): the hostile mobs inside each dungeon with their levels and ranks (`spw`, `npc`, `nfac`) and each dungeon quest's reward items (`qrw`). Also outside `questdb/data/`: where innkeepers stand (`route/build_inns.py`), creature and object names for the Farming page, its map tables, and for the fishing pages its drop, fishing node, sighting and auction price tables, its terrain grids (`tgrid`, `agrid`, `abord`, `zbord`) and the shop visits and spots in its raw recordings (`combed/`, `recorded/`) | `c1074ed` | GPL v3 |
| [Forever Dungeon Routes](https://github.com/Checkov23/ForeverDungeonRoutes) by Checkov23 | `ForeverDungeonRoutes/Data/` only (`Dungeons`, `Encounters`, `Entrances`, `DefaultRoutes`, `WingPortals`, and from `Floors` and `Pictures` only the numbers that tie a floor picture to the world: `world` and `frame`), read by `route/build_dungeons.py` into the addon's `Data/Dungeons.lua`: which dungeons and floors there are, boss order, boss and rare spots, route lines, floor links and entrances. The floor numbers are only used at build time, to tell whether a fight players logged was at the spot the route names. Not its `Rooms` or `MapNotes`, not its `maps/` (the new dungeons' map pictures are by Santiago Reyes and are not under its licence), not its `tiles/` (Blizzard art), and not its notes: every line a player reads in our dungeon guides is our own wording or the game's own boss name. A spot from it is only marked as walked once it was confirmed in the game | `c5361eb66dfa9d8ac83e361fbfa909a47419dfd6` | GPL v3 or later (MIT up to its 1.5.6) |
| [LibForeverProfessions](https://github.com/Danpiel/foreverdata) by Danpiel | `professions.json` (every recipe Forever has now, which ones you start with, what a trainer asks and charges, which vendors, quests and creatures have the rest, and what a dish does) and `factions.json` (the names of the standings a seller asks for); never its `recipe_instances` (part of it comes from AtlasLoot). Read by `route/build_professions.py` into `NakisEmber_Trades` and by `route/fishing_catches.py`. Data: Danpiel's LibForeverLoot, LibForeverFactions, LibForeverProfessions and LibForeverQuests (MIT), built from World of Warcraft: Forever's game data (names and game content (c) Blizzard Entertainment), EG Link data by Efficient Games (https://efficient.games, CC BY 4.0, changed: combined, filtered, rounded) and AllTheThings (MIT). Also seen by Chain Reaction's players (MIT) | `bb699f2` | MIT; the EG Link part CC BY 4.0 |
| [EG Link](https://github.com/JIVESCORP/eg-link-output-wowf) by Efficient Games | `data/wowf/` and `data/wow_classic_beta/`, what players' games saw on Forever: where players stood at a quest giver's, trainer's or vendor's window and which quests were offered and taken there, where objective counts went up, the server's own quest description (objectives in order, levels, the item that starts a quest), its scan of which quests the live server still has open, the quests characters had already done when they took another (an upper bound on what it needs first), boss fights and where in an instance they were fought (combat-log positions), and items seen in loot windows. Also, not in `questdb/data/`: vendors' wares, chests, catches and boss rolls in the Farming page's tables (`route/forever_counts.py`), the skill trainers ask (`tools/trainer_ranks.py`) and herbs and veins in Forever's own zones (`route/build_gathering.py`), from `c98f75e4`. Read by `tools/read_eglink.py`, `tools/observed.py` and `tools/dungeons.py`. **Data from [Efficient Games](https://efficient.games), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).** We changed it: positions are grouped and rounded, counts become yes or no, and it is merged with the other sources | `c98f75e` | CC BY 4.0 |
| [QuestieDB](https://github.com/Questie/QuestieDB) by the Questie team | `src/corrections/Forever/traces/` (QuestieTrace: spawns, quest starts and ends, objectives, drops, quest relations as players' games saw them), the hand fixes in `src/corrections/Forever/forever*Fixes.lua`, `src/corrections/enum/zones.lua` for zone ids, and `support/Forever/Zones/` (`dungeons.lua`, `areaIdToUiMapId.lua`, `instanceIdToAreaId.lua`: which area is which dungeon, and where its door is), `support/Forever/QuestXP/xpDB-traces.lua` (the XP hand-ins paid in players' recorded games; not `xpDB-classic.lua`). Read by `tools/read_questiedb.py` and `tools/dungeons.py`. Never `src/corrections/Forever/generated/` (a Wowhead import) and no hand fix whose comment rests on Wowhead. Not the Questie name or logo | `406706f` | GPL v3 terms (its `LICENSE.md`) |
| [cMaNGOS classic-db](https://github.com/cmangos/classic-db) | `Full_DB/ClassicDB_1_12_1_z2815.sql.gz`, from the `creature` table: the world x, y and z of the spawns of NPCs who give or take our quests, so the ground (`addon/NakisEmber_GroundEast`, `_GroundWest`) knows which floor they stand on. Read by `tools/build_heights.py` into `questdb/data/spawn-heights.lua`; its spawns on a dungeon's own map also say who stands inside that dungeon (`tools/inside_spawns.py`, via `tools/read_cmangos.py`). `tools/inside/make_stops.py` also reads its objects, names, shared spawns and quest trigger spots, to find which of the guide's places lie under water (`addon/NakisEmber_Inside/Dive.lua`). The game's content stays Blizzard's (its `COPYRIGHT.md`) | file name above | GPL v3 |
| [cMaNGOS classic-db](https://github.com/cmangos/classic-db) | the same file, the `creature_movement` and `creature_movement_template` waypoint tables: the road a quest mob with one spawn walks, up to 8 places along it. Read by `tools/read_walks.py` into `data/walks.json`, then `route/build_rounds.py` into `addon/NakisEmber/Data/Rounds.lua` (the arrow's loop). The game's content stays Blizzard's | file name above | GPL v3 |
| [cMaNGOS classic-db](https://github.com/cmangos/classic-db) | the same file, the `quest_template` table: which quests never go in the log because the giver opens the hand-in window only with an item in your bags (Method 0 with an item to bring), and which item and how many. Kept in `hints/in-hand.json`, read by `route/build_route.py` (`in_hand`). The game's content stays Blizzard's | file name above | GPL v3 |
| [cMaNGOS classic-db](https://github.com/cmangos/classic-db) | the same file, its loot, vendor, trainer, fishing, object and creature tables: what foes and chests give and how often, who sells and teaches what, where herbs, veins and schools of fish are. Not in `questdb/data/`: the tables of the Farming page, gathering, trainers, recipes and fishing (`route/farm_sources.py` and the builders that use it, `route/build_gathering.py`, `route/fishing_*.py`). The game's content stays Blizzard's | file name above | GPL v3 |
| [Polestar forever-db](https://github.com/fitzforge/polestar) by Fitz and contributors | `forever-db/data/` quest, quest_start, quest_end, quest_objective: quest givers, hand-ins, objectives, XP and which quests repeat, where the sources above leave them empty; and what a dungeon quest pays (`addon/NakisEmber/Data/DungeonXP.lua`, by `questdb/tools/build_dungeon_xp.py`) | `faf271e1798a8e984bcf1983a5a5deb93d971d59` | GPL-3.0-only |
| [Factoruide](https://github.com/brouznouf/factoruide) by brouznouf | `data/forever.sqlite.zst`, only rows that do not cite Wowhead: quest givers and hand-ins, quest and NPC/object names and levels, objective text, where the other sources leave them empty (`tools/fill_factoruide.py`) | `4135357e4f693e309804a3d38035ab3ece232095` | GPL-3.0 for the compilation, third-party parts under their own terms (see below); code MIT |
| [Drop Tables](https://github.com/valcheffnet/DropTables) by its contributors | `data/shared.json`, counts and creature ids only: how often the mobs that carry a quest-starting item drop it, from bodies players opened in Forever. Read by `tools/read_droptables.py` into `corrections/drop-tables.json`. We changed it: counts became a chance per kill. Also, not in `questdb/data/`: what every mob was found to carry and give when skinned, counts and ids only, in the Farming page's tables (`route/forever_counts.py`, from `5845d8d6`). Not its code and not its mob names. Credit: "Forever Drop Tables contributors, https://github.com/valcheffnet/DropTables" | `55c84ef` | CC BY-SA 4.0 for the data |
| TinyDB by Tiny Elf (the addon, its `Data/Recorded.lua`) | Not in `questdb/data/`: only the Farming page's tables (`route/build_farm_drops.py`, which the Gear page reads too): loot from bodies opened in the live game, kills inside dungeons, quest rewards, vendors' wares and recipes. Its name and pictures are not used | the file recorded up to Dec 2026, kept in `.sources/tinydb/` | GPL v3 or later (its licence covers the recorded data) |
| [wowsims/forever](https://github.com/wowsims/forever), the wowsims team's Forever simulator | Not in `questdb/data/`: the level 60 stat picks in `addon/NakisEmber_Gear/Gear.lua` lean on the weights it publishes and on runs of it (`tools/simweights`), rounded and changed by our own judgement. None of its code is in the addon | commit a281b2b1 | MIT |
| [VSCO 2 Community Edition](https://versilian-studios.com/vsco-community/) by Versilian Studios, through the npm package `tiny-orchestra` 0.2.0 | Not data: two marimba notes (F4, C5) in `tools/sound-src/`, which `tools/make_sounds.py` turns into `addon/NakisEmber/Sounds/buff.ogg` and `lure.ogg` (trimmed, faded, a little room added) | CC0 1.0 (public domain) |

Order: AllTheThings and pfQuest, then forever-db fills gaps, then what players' games saw
(EG Link and QuestieDB's Forever traces, `tools/observed.py`) settles where things stand and who
gives what, then our `recorded/` and `corrections/` win over all of them. `data/meta.json` (`foreverdb`) counts what it filled and
where it disagreed with what we already had.

pfQuest's README says its vanilla database is generated from the VMaNGOS project's world
database. pfQuest itself ships that data under the MIT licence below, and VMaNGOS is GPL v2 or
later, so both may be used in a GPL v3 work.

forever-db's notes say QuestieDB's generated Forever data was built by the Questie team
from Wowhead's Forever pages, and that older Questie contributions were never formally
licensed. We ship no file from Wowhead and no row we know to come from there. This is what we do for that:

- `tools/taint.py` reads QuestieDB's generated delta-base files at the pinned commit (every entry names its
  wowhead.com/forever page) and removes from forever-db every fact those files touch: names, levels, givers,
  hand-ins, objectives, objective text, spawn spots, drop lists, and what a school of fish or a box holds. Every
  table of ours that reads those facts from forever-db reads them through it.
- forever-db's vendor table (`vend`) can't be cut that way, so nothing reads it.
- The Polestar and Factoruide gap fillers skip the same claims, and Factoruide rows that cite Wowhead are
  skipped whole.

A source of its own that holds the same fact (AllTheThings, pfQuest, EG Link, QuestieDB's traces, cMaNGOS,
VMaNGOS, recordings) still gives it. forever-db's remaining parts are taken under GPL v3 as it offers them.
forever-db keeps no origin for each row, so this is as far as we can check. If you know of a row that should not
be here, please tell us.

ForeverTDB (TrinityCore, GPL v2 with no "or later") was read for a time and is no longer: GPL v2-only
data can't be mixed into a GPL v3 work. What it alone gave is taken out.

`client/tables.json`, when present, holds facts read from the game client's own data
tables (recipe reagents, what recipes make, skill-up thresholds, flight routes, names),
fetched per client build from wago.tools by `tools/client_tables.py`. The raw tables
are not kept.

Not used, on purpose: Polestar's code, guides, routes, step order and guide text (only four of its open
GPL-3.0-only quest tables are read, below), Wowhead and other database sites (no licence to reuse).
foreverchanges.pro is used only for per-zone quest counts as a cross-check (`reference/`); none of its data is copied.

The short how-to notes on the dungeon pages are facts from players' notes and a public guide, in our own words. No text
is copied.

---

## AllTheThings

```
MIT License

Copyright (c) 2026 AllTheThings WoW Addon

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## pfQuest

```
MIT License

Copyright (c) 2017-2021 Eric Mauser (Shagu)

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## LibForeverProfessions

```
MIT License

Copyright (c) 2026 Danpiel

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

---

## Forever Dungeon Routes

Copyright (c) 2026 Checkov23. From its 1.5.7 on it is under the GNU General Public License, version 3 or
(at your option) any later version; versions up to 1.5.6 were MIT. Its `LICENSE` at the pinned commit is the
GPL v3 text, which is at the end of our own licence file. We read only its `Data/` tables (above) and
changed them: they are merged with where players' games logged the fights, and every line of text is ours.

## EG Link (Efficient Games)

Its README asks for this credit, and its `LICENSE` is the Creative Commons Attribution 4.0
International text (https://creativecommons.org/licenses/by/4.0/legalcode):

> Data from [Efficient Games](https://efficient.games), licensed under
> [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Its README adds that World of Warcraft game content in the data stays Blizzard Entertainment's;
the licence covers Efficient Games' own collection. We changed the data (grouped and rounded
positions, merged it with the other sources); CC BY 4.0 material may be used in a GPL v3 work
(Creative Commons' compatibility list), and the credit above stays with it.

---

## QuestieDB

Its `LICENSE.md` at the pinned commit says the Questie team allows copying, changing and sharing
QuestieDB under the terms of the GPL v3, that contributions after 21.10.2026 are GPL v3, and that
older Questie contributions were never formally licensed. It also says it can't promise that every past
contributor agrees, and that in doubt its content should be treated as all rights reserved. We take what we use
on the GPL v3 terms it offers, the same way forever-db does (below). The Questie name and logo are not used.

---

## forever-db

forever-db's own notice (`LICENSE-DATA.txt` at the pinned commit), for its whole database. Where it says
"used", "we" or "this project", it speaks of forever-db and not of Embertrace, and it names more than we
read (see under it). It is copied as it stands, except where it pointed at a file of its own: there we
say, in square brackets, where that text is.

```
WoW Forever database (forever-db / ForeverDB)

This data is merged from several open World of Warcraft Classic / WoW Forever databases,
cross-checked against each other, plus in-game recordings made by WoW Forever players
with Command Center's recorder. The merged data as a whole is distributed under the
GNU General Public License v3.0 [its text is at the end of our own licence file].

Sources and their licences:

- QuestieDB (https://github.com/Questie/QuestieDB) - WoW Forever quests, NPCs, items,
  objects and map positions, including its Forever corrections. Offered by the Questie team
  under the GNU GPL v3; their LICENSE.md notes that older Questie contributions were never
  formally licensed. Questie's name and logo are not used.
- VMaNGOS world database (https://github.com/vmangos/core) - GNU GPL v2 or (at your option)
  any later version, used here under GPL v3.
- cMaNGOS classic-db (https://github.com/cmangos/classic-db) - GNU GPL v3.
- AllTheThings (https://github.com/ATTWoWAddon/AllTheThings) - MIT licence, copyright (c) 2026
  AllTheThings WoW Addon; [its full text is above]. Its WoW Forever database sources (quest
  givers, quest levels, positions, rewards, vendors, drops) and the WoW Forever client tables it
  ships (items, flight masters, maps, zones, achievements, criteria, holidays, recipes, item
  effects, transmog sets, battle pets; Blizzard Entertainment's game data, exported by wago.tools).
- LegacyForever (https://github.com/cjber/legacy-forever) - GNU GPL v3 or later: WoW Forever's
  Legacy challenges, exploration areas and reviewed criterion locations.
- Shortest Path Forever (https://github.com/cjber/shortest-path-forever) - GNU GPL v3 or later:
  flight paths and times, boats/zeppelins and their timetables, portals, teleports, dungeon
  entrances, trainers and other town services.
- pfQuest database (https://github.com/shagu/pfQuest) - MIT licence, copyright (c)
  2017-2021 Eric Mauser (Shagu); [its full text is above].
- Drop Tables (https://github.com/valcheffnet/DropTables) - data under CC BY-SA 4.0, credited as
  "Drop Tables contributors, https://github.com/valcheffnet/DropTables"; [https://creativecommons.org/licenses/by-sa/4.0/legalcode].
  Its loot counts, money, skinning and kill spots recorded on WoW Forever were changed by this
  project (turned into drop chances per kill, gold per kill, skinning chances and map spots, and
  merged with the other sources). They include counts from Blackthornes Farmer (MIT licence,
  copyright (c) 2026 Blackthornes), "Data from Efficient Games (https://efficient.games), licensed
  under CC BY 4.0" and "Data from Everloot (https://everloot.app), CC BY-SA 4.0". CC BY-SA 4.0
  material may be shared under GPL v3 (Creative Commons' compatibility list); the Drop Tables data
  itself stays under CC BY-SA 4.0. The Drop Tables addon's code is not used.
- Kovarel (https://kovarel.com/wow-forever/factions) - WoW Forever reputation reference (rewards by
  standing, the quartermasters who sell them, quests and the reputation they give), used with
  Kovarel's permission (December 2026) and credited with this link back. Kovarel compiles it from
  the game client, its own in-game cache captures and public community reference data; the
  underlying game facts are Blizzard Entertainment's. It only fills gaps: the Forever client and
  in-game recordings always win.
- Zone borders (zbord, abord, agrid) are worked out from the WoW Forever client's own terrain files
  (each ADT map chunk's area ID), read by file ID from wago.tools for the client build. The way the
  terrain is read follows OpenMap's tools (MIT, Copyright (c) 2026 OpenMap contributors,
  https://github.com/openmap-world/openmap); no OpenMap code or data is copied.
- The insides of every cave, house, tower, bridge and city (`addon/NakisEmber_InsideEast` and `_InsideWest`, `Inside_*.lua`): floors,
  stairs, doors and lifts, and how deep the guide's places under water lie (`addon/NakisEmber_Inside/Dive.lua`), measured by
  `tools/inside/` from the WoW Forever client's own files (map tiles, building and object shapes, liquids and tables, build 1.60.1.71619),
  read by file ID from wago.tools. Which floor somebody stands on comes from cMaNGOS classic-db and forever-db (both above) and our own
  recordings. Only what was measured is here: none of the game's models, pictures or code.
- Translations: the WoW Forever client's own texts per language (game data, read from wago.tools by build),
  QuestieDB's Forever translations (l10n/Forever, GPL-3.0) and pfQuest's (MIT).
- Flight times (ftime, and the legs behind ftimeEst): InFlight Taxi Timer's built-in Classic Era and
  WoW Forever times, https://github.com/LudiusMaximus/InFlight, MIT License, Copyright (c) 2009-2024
  TotalPackage, 2022 Deranjata, 2025-2026 LudiusMaximus; [Embertrace passes on none of its numbers]. Only the
  numbers are used (read from its Defaults.lua); none of its code is shipped. Times recorded in game
  by Questicus replace them.
- WoW Forever in-game recordings (Command Center's recorder).

Wowhead is not scraped by this project.

World of Warcraft and all related names are trademarks of Blizzard Entertainment.
This project is not affiliated with Blizzard Entertainment or with any of the projects above.
```

Of that list we read no Kovarel table (vend, qrep, repitem, repnpc, rfaci, kovrep) and no InFlight table (ftime,
ftimeEst). The fishing pages do read, from forever-db's raw recordings, what a shop showed the players who opened it
(the recordings call that `vend` too): that is what its players' games saw, not Kovarel's table.

The Drop Tables data we read ourselves (the row above) holds the same three parts: Blackthornes Farmer (MIT licence,
Copyright (c) 2026 Blackthornes, its text below), Efficient Games (CC BY 4.0) and Everloot ("Data from Everloot (https://everloot.app)",
CC BY-SA 4.0).

```
MIT License

Copyright (c) 2026 Blackthornes

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

---

## The rest

- Shortest Path Forever (https://github.com/cjber/shortest-path-forever) by Cillian Berragan, GNU GPL v3 or
  later: when it is installed, Embertrace asks its public addon interface (`ShortestPathForever.API.WalkPath`) for
  the walking path to a quest spot and leads you along its bends (`addon/NakisEmber/Spf.lua`). The live call
  copies nothing.
- Shortest Path Forever's walking maps (Cillian Berragan, GNU GPL v3 or later, version 1.61.0): read offline by
  `questdb/tools/build_ways.py` (with `spf_router.py`, a small harness that runs its router files headless) to
  find which quest spots stand under a roof or rock and where that cover begins (the cave mouth, the door, the
  foot of the tower). The same maps make the ground the arrow walks on (`addon/NakisEmber_GroundEast` and
  `_GroundWest`, by `tools/build_ground.py`, and `Data/Winding.lua` from that ground; the fishing pages read
  that ground for where you can swim and stand) and the passes between zones
  (`Data/Gates.lua`, by `tools/build_gate_seeds.py`); its trainer list (`Data/Services.lua`) says where trainers
  stand, and its boat and portal ends are where ours are (`Data/Crossings.lua`). Only these results ship, taken
  under the GPL v3: none of its maps or code. Its recorded city trails come from Polestar and are not used.
- Polestar's open quest data (https://github.com/fitzforge/polestar, `forever-db/data/`, version 2026.12.1,
  commit `faf271e`) - GNU GPL v3 only (its datapackage.json): the `quest`, `quest_start`, `quest_end` and
  `quest_objective` tables. Polestar assembled them from QuestieDB, EG Link, cMaNGOS classic-db, VMaNGOS and
  Factoruide, ForeverTDB and pfQuest (MIT); its NOTICE.md carries those credits and the
  pfQuest notice. Read by `questdb/tools/fill_polestar.py`, which fills only fields the other sources left empty
  (today one hand-in and one objective, and places looked up from our own spots) and marks them `polestar`;
  `questdb/tools/build_dungeon_xp.py` reads its quest table for what dungeon quests pay. Not read: its spawn, npc, object and prerequisite tables, its
  own layer (mechanic, step, note: CC BY 4.0), its guide routes and its guide text.

- Factoruide (https://github.com/brouznouf/factoruide, commit `4135357`): the quest database `data/forever.sqlite.zst`,
  GNU GPL v3 for the compilation and the parts Factoruide holds rights on (its data/LICENSE; VMaNGOS GPL-2.0-or-later
  and cMaNGOS GPL-3.0 inside), third-party parts under their own terms (Questie's data has no stated licence,
  AllTheThings and pfQuest data are MIT, game data is Blizzard's); code MIT. Compiled by
  brouznouf from the game client, QuestieDB, VMaNGOS, cMaNGOS, AllTheThings (MIT), pfQuest (MIT), EG Link (CC BY 4.0),
  Wowhead and players' sightings; its NOTICE.md carries the credits. We read only rows whose `sources` do not
  include Wowhead (and drop QuestieDB-only rows that the Wowhead-built delta-base touches), through
  `questdb/tools/fill_factoruide.py`, only where a field is still empty, marked `factoruide`. Not read: its spawn
  spots, NPC paths, respawn times, guide data.
- EG Link's creature cache (`creature_details.enUS.json`) also gives NPC names, and its quest cache the objective
  line, where the sources before left them empty.

Wowhead is not scraped by this project. What we filter out for its sake, and how, stands above under the table.

World of Warcraft and all related names are trademarks of Blizzard Entertainment.
This project is not affiliated with Blizzard Entertainment or with any of the projects above.
