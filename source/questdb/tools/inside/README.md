# How the inside maps are made

These scripts make `addon/NakisEmber_InsideEast/Inside_0.lua`, `Inside_2991.lua` and `addon/NakisEmber_InsideWest/Inside_1.lua`: the
floors of every building and cave people can walk into, as flat pieces, with the doors, stairs, leaps and lifts between them and the land
outside. They also put single squares of the land right in `addon/NakisEmber_Ground*/Ground_0.lua` and `Ground_1.lua`.

    export EMBER_WORK=/a/folder/of/your/own        # outside the repository, about 3 GB
    bash questdb/tools/inside/make.sh              # everything, into the repository's own addon folder
    bash questdb/tools/inside/make.sh ADDON 5      # into another addon folder, from step 5 on

**The one trap.** The maps name the way points of the land by number, and the numbers belong to one very ground file. So the ground is put
right first (step 2), and the maps are made and packed from that same ground. Whenever a ground file changes, run again from step 6.

## What it needs

Python 3 with numpy, scipy and lupa; g++ (and a PC processor with AVX2, as nearly all since 2013); node with npm (step 1 fetches `recast-navigation` 0.44.0, MIT, into the work folder); 4 GB of memory
for 4 processes (`PARTS=2` for fewer). Step 2 also wants a clone of Shortest Path Forever, as `../build_ground.py` says.

## Where the data comes from

- The game's own files and tables (the shapes of land, buildings and things; lifts, rooms, trigger spots): fetched by number from wago.tools by
  `casc.py`, kept in the work folder, never part of this repository. They belong to Blizzard Entertainment.
- Where people, things and lifts stand: the full database of cMaNGOS classic-db (GPL v3), in `questdb/.sources/cmangos` or where `CMANGOS_DB` says.
- The walking maps under our ground, and boats and zeppelins: Shortest Path Forever (Cillian Berragan, GPL-3.0-or-later), in
  `questdb/.sources/spf` or where `SPF_ROOT` says.
- The guide's own places: `route/`, `questdb/data` and the addon.
- Two lists that are not here, and may be missing: `heights/hz.json` in the work folder (how high players stood beside whom, from the history of
  forever-db, GPL v3) and `heights/evidence.json` (what quest texts say about a place: "deep in a cave"). Without them some
  200 of 19,000 places say something else about their floor.
- `squares_0.json`, `squares_1.json`: our own, each with its reason. They were found by measuring the squares of the land against the real
  shapes: steps too steep or walled off are shut, open ones opened and wrong heights set right, kept only where trial walks got better.

## The steps, and how long they take (4 processes; the files already fetched)

| step | scripts | what comes out | time |
|---|---|---|---|
| 1 | casc, here, truth_db, make_stops | tables, compiled parts, who stands where, the guide's places | 1 min, more to download |
| 2 | ../build_ground, patch_ground | the land, then our squares put right in it | half an hour a land, then 3 min each |
| 3 | allwmo, liftfacts, kinds, bend | every building, every lift, the floors of each kind of building; two bent stairs cut where they bend | 3 min |
| 4 | liftstops first, places, mesh | which floors people get to, and the pieces made of them | 9 min |
| 5 | solid | what stands in the way | 4 min |
| 6 | skin, doors4 prep | the land around each building, and how big each stretch of it is | 2 min |
| 7 | shutsides, hopsides, bits | doors, sides that are shut, leaps, scraps of floor | 4 min |
| 8 | roadkind, liftstops, marks | roads over pieces, where lifts stop, rooms by name | 1 min |
| 9 | floors/make, spotsmake | which floor every place of the guide is on | 15 min the first time |
| 10 | nextto, leaps, leapsjoin | buildings that touch, leaps down to the land | 1 min |
| 11 | pack | the files of the addon | 5 s |

The result need not be the same to the last byte on another disk: where two joins of pieces are equally good, mesh.py takes the one it reads
first, and the disk decides in which order the files of step 4 are read. About one kind of building in eight has such a pair.

Between two pieces there can be a crack or a kerb that the floors of the map don't have, though everybody walks over it. Step 4 notes each one it
finds. In the kinds of building named in `HOLES` (`twins.py`) such places get a join of their own; some 500 more are known in other buildings and
are left alone on purpose, because nobody was seen to be led astray by one. Walk a building before you add it there.

Where the maps are known to be wrong the arrow does without them: `I.WRONG` in `addon/NakisEmber_Inside/Inside.lua` lists the places it is then led
to by the open land alone, as it was before there were any: two piers, a boat behind a big house in Auberdine, the innkeepers of Dalaran and of
Razor Hill (this one only from the hills round it). Whoever mends one of them here takes it off that list, and off the test that guards it
(`test_the_places_they_have_wrong`). Everywhere else the net finds out by itself (`I.vainly`).

What each script says goes to `log/` in the work folder. `world.py` with `world.cpp` is the real world as somebody on foot finds it; most of
the others ask it. `make_dive.py` makes `addon/NakisEmber_Inside/Dive.lua` by itself, after step 1, and says how.
