# 0464 — The game reads the bake as Godot binaries: twins, row files and packed columns, through typed readers
Status: accepted
Date: 2026-12-21   Decided by: the user (source decisions 2026-12-05 to 2026-12-21)
Tags: bake, release, store, perf, memory, architecture   Tickets: FEAT.519, PERF.83, PERF.167, PERF.168, PERF.169

Note: Accepted (merges three accepted decisions; no new rule); the packed columns are being built (PERF.167, PERF.168, PERF.169).

## Evidence
- 2026-12-05: "For the tests we were saying we want godot binaries, to improve loading. right?" (0262)
- 2026-12-09: "instead of json files in the end, write binary. Game reads only binary. THIS was desired, not twins" (0310)
- 2026-12-21: "May we invent a nice optimal in memory structure for the world storage? Which would profit all access types we have?"; "Ok,
  this may be done, centralized room data." (0453)

## Decision
**Twins** (from 0262)
1. A JSON bake output the game reads (`TWINNED` in `bake/shared/godot_variant.py`) has a binary twin NAME.var beside it: Godot's Variant
   encoding of what JSON.parse gives (every number a float, the JSON's keys and order), in FileAccess's compressed file (deflate).
2. One writer, `godot_variant.py`: deterministic, called where the files are final and by the store pull (`write_missing`: a twin missing
   or older than its JSON). One reader, `WorldPack` (src/shared/map/world_pack.gd), with `FileAccess.get_var()` and no JSON fallback:
   a JSON without its twin is a loud error naming the step that writes it. Tools may read JSON. The game reads no SQLite.
3. Twins are world-pack outputs carried by the store push, never in git.
4. Not twinned: found_land.json (it is written again after the bake); the hand's and the play's files in data/world (exits.json,
   features.json.gz, room_notes.json.gz, map_lineage.json, rule_settings.json).
5. `tests/test_world_pack_twins.py` forbids parsing a twinned file's JSON in src/ (ratchet 0) and holds the encoder to Godot's bytes.
   `world_pack_twins_smoke` holds each twin deep-equal to its JSON. A test's own world file gets its twin from `write_twin()`.

**Row files** (from 0310)
6. A table of records (the rooms' facts; the edge table with its door faces and exit doors) is a row file: one Godot compressed file
   with `format: "rows"`, a `version`, a small `head`, the writer's `defaults` and, per table, an index (key -> row number), the rows'
   starts and one byte blob. A row is one Variant-encoded dictionary, sparse: a key equal to its default is left out, and so for
   each record of a nested field. A table may say `packed: "deflate"`: each row deflated on its own.
7. **The game never decodes a table.** `WorldRows` (src/shared/map/world_rows.gd) is the one reader: it keeps the bytes and decodes one
   row when asked, behind a bounded cache. `BakedRooms` and `BakedEdges` hold a `WorldRows` and nothing else of the table; an
   `EdgeWay` is made from one row on demand.
8. The defaults have one owner, `bake/shared/game_defaults.py` (it imports nothing). They travel in the file, read-only at every depth.
   The edge step makes a new edge from the same table. The game holds no defaults table.
9. One writer: `game_file.py rows_file(head, defaults, tables)`; `game_rows.py` (`FILES`) alone knows which bake files are tables
   and what they hold. Neither encoder imports `game_rows`, and `godot_variant` never holds `game_file`, so a change to
   the row format moves no twin-writing step. The steps that write the two
   JSON files call `game_rows.write()` until the store export writes the row files itself (FEAT.586).
10. Nothing walks a whole table at load. A caller that needs one fact of every record asks the writer for a column in `head`. The
    overlay's looks are asked per room (`MapOverlay.looks` is a callable). The baked layout is decoded field by field, each field's
    source freed as it goes.
11. `WorldRows` refuses an older file and the map's load fails with its sentence. A map without a row file answers its type's empty value;
    callers ask a typed reader, never convert a raw value. A test's table goes through the same Python writer. The room table (`map.var`, PERF.168) is
    the one exception: an edited seed, a test and the demo stage are packed in the game by `RoomTable`, which writes no file, and
    `tests/room_table_smoke.gd` holds it to the Python writer over every room. A map with no bake folder
    reads the folder `INDEMMA_UNBAKED` names; the game never sets it.
12. The writer may add or drop fields without a version change as long as the defaults table carries them. The fact `world.row_tables`
    forbids `WorldPack.read` and `cached` of the two tables and a defaults constant in their readers; `world_pack_twins_smoke` holds every
    row, filled with the defaults, equal to its JSON row.

**In memory** (from 0453)
13. A room has a number. A fact of every room is a packed column; exits, neighbours and targets are ranges into one packed list. Numbers
    follow the room id, live in memory and in exported files, and are never in a bake key.
14. A record that repeats is held once, read-only, and pointed to by its number.
15. Texts and rare facts stay in rows decoded on demand. Geometry stays in tiles (ADR 0415, ADR 0428).
16. What changes in play (discoveries, live edits) is a small layer over data that is never written.
    The walls' facts (`WallColumns`, PERF.167) are rewritten in their own row instead: they are made at Loading, belong to the session and are fixed-width, so a layer would only add a second place to look.
17. Readers ask typed functions. No layer rebuilds the old dictionaries. Each table that moves deletes its old form in the same change.
18. GDScript first. C++ only for a loop a trace names. No Rust.
19. Order: the walls' facts (runtime only), the room table (one bake), then the rest by measured size.

## Why
Decoding a table makes one heap String per key and one Dictionary per object; two tables kept 3.6 GB. The memory goes into millions of small
dictionary entries, not into data, and swapped start memory was the largest stutter source in the logged play of 2026-12-17.

## Consequences
- Everything is still prepared and kept at Loading (ADR 0469, 0428). The gain in the running game is not measured yet; each ticket
  records its own.
- Rows deflated one by one take more disk than a whole file: rooms.var 40 MB, edges.var 34 MB.

## Replaces
- 0262: carried in 1-5. Dropped: rooms.var and edges.var (0310); the list of twinned files (the code owns it, now longer); the list of JSON
  files tracked for now.
- 0310: carried in 6-12. Dropped: the measured load times and the landing notes.
- 0453: all carried (13-19).

## Sources
ADRs 0262, 0265, 0310, 0328, 0404, 0428, 0453; `bake/shared/godot_variant.py`, `game_file.py`, `game_rows.py`, `game_defaults.py`;
docs/contracts/facts.json.
