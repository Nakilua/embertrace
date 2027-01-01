# Third-party data in this folder

- `Inside.lua` is our own work: it reads the maps of the insides (`Inside_*.lua` in `NakisEmber_InsideEast` and
  `NakisEmber_InsideWest`; where they come from is told there).
- `Dive.lua`: the places of the guide that lie under water, and how deep. Made offline by `questdb/tools/inside/make_dive.py`
  from the spawn heights of cMaNGOS classic-db (https://github.com/cmangos/classic-db), GNU GPL v3, and from the height of the
  water in the game's own files, read through wago.tools (https://wago.tools).
- The game's world stays Blizzard Entertainment's.

This folder is under the GNU GPL v3 (LICENSE.txt).
