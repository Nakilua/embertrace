# Third-party data in this folder

The ground of each continent (`Ground_*.lua`): which 8-yard squares can be walked, swum or not crossed at all,
floor by floor, how high each lies, the ways between places, and which floor the game's people and objects stand on.

- Made offline by `questdb/tools/build_ground.py` from the walking maps, docks, portals, lifts and spawn heights of
  Shortest Path Forever by Cillian Berragan (https://github.com/cjber/shortest-path-forever), GNU GPL v3 or
  later. The terrain is measured again on our own, coarser grid; none of its code is here.
- The spawn heights in it come from cMaNGOS classic-db (https://github.com/cmangos/classic-db), GPL v3.
- Some squares on hills and cliffs are put right after that (`questdb/tools/inside/patch_ground.py`): we measured them from the shape of
  the land in the game's own files, read through wago.tools (https://wago.tools). No file of the game is here.
- The game's world stays Blizzard Entertainment's.

This folder is under the GNU GPL v3 (LICENSE.txt).
