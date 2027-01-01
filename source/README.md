# Where Embertrace's tables come from

The big tables in the addon (routes, quests, places, the ground under the arrow) are made by scripts. Here they are, with the small files we write by hand for them. They are free software under the GNU GPL v3, like the addon's own code. The full text is in [LICENSE](../LICENSE).

- `route/` plans the routes and makes the tables for professions, farming, fishing, dungeons, item sets and level 60. `route/fixes/` holds our corrections, zone by zone.
- `questdb/tools/` makes the quest database, the lookup, the spawns and the ground the arrow leads over. `questdb/corrections/` and `questdb/hints/` hold our corrections to the data.
- `questdb/sources.json` names the sources and the version we used of each. What we take from them, and their licences, is in [THIRD_PARTY.md](../THIRD_PARTY.md).

The first line of each made file in the addon says which script made it. The files that name none are written by hand, so they are their own source.

## Making a table yourself

You need Python 3 and git. Some scripts also need the Python packages `lupa`, `numpy`, `scipy` or `zstandard`.

1. Put the addon's folders into a folder called `addon`, next to `route` and `questdb`.
2. Run `python3 questdb/tools/fetch_polestar.py` and `python3 questdb/tools/fetch_factoruide.py`. They fill gaps; without them the build goes on and says so.
3. Run `python3 questdb/tools/build.py`. It fetches most other sources into `questdb/.sources` and makes the quest data.
4. Run the script of the table you want. The first lines of each script say what it reads, what it writes and what it needs. A few sources have to be put in place by hand; `sources.json` says which and where.

## What isn't here

- What our own play recorded (`questdb/recorded/`), because it is personal. Without it a few spots, doors and drop chances come out a little different. The finished tables, with them, are in the addon.
- The facts we read from the game client's own tables (`questdb/client/`, all but one small list). `client_tables.py`, `client_item_names.py`, `item_starts.py`, `area_grid.py` and `trainer_ranks.py` in `questdb/tools` make them again, and a script that needs one says which.
- The quest counts from another site that we check our coverage against (`questdb/reference/`).
- The scripts that draw the pictures (`tools/make_...`). The artwork isn't open, as the licence says.
- Checks that need our whole workshop, such as `route/roadwalk.py` and `tools/gear_check.py`. A remark may name one.
