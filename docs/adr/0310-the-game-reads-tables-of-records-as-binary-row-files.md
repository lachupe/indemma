# 0310 — The game reads tables of records as binary row files
Status: accepted
Date: 2026-12-10   Decided by: the user (the format: Fable with the Bake reshaping session)
Tags: bake, release, store, perf, architecture   Tickets: PERF.83, FEAT.586
Supersedes: 0262 for the tables of records (rooms.var, edges.var); 0262 stands for the other twins

## The user's words
> Why do they peak at 10? Why is the game MUCH slower then it used to be on the laptop, dammit. We did like 20 perf tickets, which
> supposedly should have sped it up

> instead of json files in the end, write binary. Game reads only binary. THIS was desired, not twins

(2026-12-09.)

## Decision
- A table of records the game reads (the rooms' facts, the edge table with its door faces and exit doors) is a **row file**: one
  Godot compressed file holding `format: "rows"`, a `version`, a small `head`, the writer's `defaults` tables and, per table, an
  index (record key -> row number), the rows' starts and one byte blob. A row is one Variant-encoded dictionary, **sparse**: a key
  whose value is the defaults table's is left out, and so for each record of a nested field (a room's exits). A table may say
  `packed: "deflate"`: each row deflated on its own.
- **The game never decodes a table.** `WorldRows` (src/shared/map/world_rows.gd) is the one reader: it keeps the bytes and decodes
  one row when asked, behind a bounded cache; `value(table, key, field)` answers the row's value or the file's default.
  `BakedRooms` and `BakedEdges` hold a `WorldRows` and nothing else of the table; an `EdgeWay` is made from one row on demand.
- **The defaults have one owner, the bake** (`bake/game_rows.py`): the writer puts them in the file and the reader fills from the
  file. The game holds no defaults table (`BakedRooms.PLAIN`, `NO_EXIT`, `BakedEdges.NO_DOOR` and `EdgeWay.from_dict`'s own
  defaults are deleted).
- **One writer**: `bake/godot_variant.py rows_file(head, defaults, tables)`, a function any export step calls. Until the store
  export writes these files itself (FEAT.586), `write_twin()` of rooms.json.gz and edges.json.gz writes the row file from the
  JSON, so every step and tool that reads the JSON is unchanged.
- **Nothing walks a whole table at load.** A caller that needs one fact of every record asks the writer for a column in `head`;
  the overlay's looks are asked per room (`MapOverlay.looks` is a callable).
- The baked layout is decoded field by field, each field's source freed as it goes; its file's shape is FEAT.586's.
- The file's shape is the fact `world.row_tables` of docs/contracts/facts.json: it forbids `WorldPack.read` / `cached` of the two
  tables and a defaults constant in their readers; `tests/world_pack_twins_smoke.gd` holds every row of the world, filled with
  the file's defaults, equal to its JSON row.

## Why
`FileAccess.get_var()` of a JSON-shaped tree makes one heap String per key and one Dictionary per object. rooms.var kept 1.6 GB and
edges.var 2.0 GB for the whole session, and building them took 12 s of a quiet machine (39 s of a loaded one for the stage). A
PackedByteArray costs its length. The rows are 310 MB of Variant bytes even sparse; deflated one by one they are 81 MB, and a row
of 2-4 KB unpacks in microseconds.

## Consequences
- Measured on one headless Godot (the ticket's table): the two tables' load 12 s and +3.4 GB -> 0.3 s and +0.1 GB.
- rooms.var and edges.var of a bake folder from before this record are refused loudly; `python3 -m bake.godot_variant twin
  data/world/rooms.json.gz data/world/edges.json.gz` writes them again without a stage, and the world pack gets a new name.
- On disk rooms.var grows from 17 to 40 MB and edges.var from 9 to 34 MB: rows deflated one by one pack worse than a whole file.
- A map without a row file answers nothing: the readers say so once and the typed readers give the type's empty value. A test's
  made-up table goes through the same Python writer (`BakedFixture.room_rows`, `edge_rows`).
- Fields of a record may be added or dropped by the writer without a version change as long as the defaults table carries them.
