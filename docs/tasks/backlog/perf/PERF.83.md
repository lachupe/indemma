---
id: "PERF.83"
kind: "perf"
status: "done"
priority: "P0"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "d19949ec7761 2026-12-10"
closed: "2026-12-16"
---

# PERF.83 — The baked room and edge tables cost 3.7 GB in the game: rows read on demand
## Goal and scope

The user, 2026-12-09: "Why do they peak at 10? Why is the game MUCH slower then it used to be on the laptop, dammit. We did
like 20 perf tickets, which supposedly should have sped it up".

The game's baked-layout load stage (`BakedMapLoad`, stage "layout") takes +5.9 GB resident and 39 s since the game reads
the baked layout (ADR 0266). Cause, measured: the baked tables are held as JSON-shaped Variant trees. Fix: a room row and
an edge record are read one at a time, on demand; the layout is decoded without a second whole copy.

Owned paths: `bake/game_file.py` (the row file's encoder and the decoder), `bake/godot_bytes.py` (the byte leaf),
`bake/godot_variant.py` (the plain twins), `bake/game_rows.py`, `bake/game_defaults.py`, `src/shared/map/world_rows.gd`, `src/shared/map/baked_rooms.gd`,
`src/runtime/map/baked_edges.gd`, `src/shared/map/edge_way.gd`, `src/shared/map/baked_layout.gd`,
`src/runtime/app/baked_map_load.gd`, `tests/world_pack_twins_smoke.gd`. ADR 0262 (the twins) gets a successor for the two
row tables.

Fact and owner: `world.row_tables`, owner `bake/game_rows.py:file_of` (the defaults: `bake/game_defaults.py`), `WorldRows` its one
reader (`tools/facts.py who`).

## Acceptance

- After the "layout" stage the game's static memory is at most 0.6 GB above the stage before it (now +3.8 GB), measured
  with `INDEMMA_MEM_LEDGER=1`; a whole-world load ends under 5.3 GB resident.
- The stage's time is named per step before and after, and no step walks every room or every edge at load.
- No reader keeps a whole decoded room or edge table; a contract check forbids `WorldPack.read` / `cached` of the two
  row tables outside their one reader.
- What a room or an edge answers is unchanged (the twins smoke holds every decoded row equal to its JSON row).

## Validation

`<scratch>/perf5859/var_cost.gd` (static memory per file read) before and after; one ledger run of an app map test;
`tests/world_pack_twins_smoke.gd`, `tests/test_world_pack_twins.py`, the baked rooms and edges smokes; quick gate.

## Decisions and evidence

One ledger run (horizon_smoke alone, land/huntbake 31576c6f13), `<scratch>/perf5859/NOTES.md`:

| stage | rss MB | static MB | at ms |
|---|---|---|---|
| load.map | 1374 | 996 | 35811 |
| load.overlay | 1758 | 1294 | 37378 |
| load.land | 2227 | 1645 | 39979 |
| load.layout | 8087 | 5438 | 78628 |
| load.ground | 8087 | 5444 | 79505 |
| load.edges | 8087 | 5485 | 80610 |
| load.commit | 8153 | 5656 | 83006 |
| test.end | 9119 (peak 9566) | 7084 | 142445 |

Static memory of `FileAccess.get_var` per file, nothing else loaded (main 0053671c19, 2026-12-09):

| file | on disk | raw | read | kept | what it holds |
|---|---|---|---|---|---|
| layout.var | 18 MB | 136 MB | +948 MB, 1223 MB with the decoded copy beside it | 397 MB | 680 k dictionaries, 9.9 M floats: every int a tagged dictionary, every packed array a list |
| rooms.var | 17 MB | 206 MB | +1638 MB | all | 8.2 M strings, 85 k distinct: every row writes ~100 fields and every exit 19, defaults included |
| edges.var | 8.7 MB | 228 MB | +2049 MB | all (EdgeWay holds the same dictionaries) | 11.2 M strings, 116 k distinct; 2.0 M dictionaries |
| overlay.var | 9.4 MB | 31 MB | +217 MB | | |
| ways.var | 3.3 MB | | +462 MB | | |

The file reads take about 5 s of the 39 s; the rest is inside the stage and is timed first.

The stage's steps, one headless Godot, nothing else in it (`<scratch>/perf83/stage_time.gd`, main 0cd402ba17, 2026-12-10, a quiet
machine; the ledger's 39 s is the same work on a loaded one):

| step | before ms | static MB |
|---|---|---|
| `LandRead.take_land`, `SettledLand.settle` | 0 | 0 |
| `BakedLayout.read` (layout.var) | 1541 | +946 |
| `BakedLayout.fill` (the decoded copy) | 4214 | +275 |
| freeing the layout's source | 414 | -828 |
| `BakedRooms.of` (rooms.var) | 2763 | +1638 |
| `BakedEdges.of` (edges.var, `EdgeWay.from_dict` of 75 380 edges, the door table) | 9269 | +1759 |
| `BakedRooms.looks` (every room) | 197 | +3 |

So the "other 34 s" are no file reads at all: every second of the stage is building and freeing Variant trees (millions of heap strings
and dictionaries), and it grows with the machine's load. Peak static 5962 MB.

The rows themselves (30 035 rooms, 75 380 edges, 5 780 door faces): even sparse against the defaults a room's look, exits and sides and an
edge's runs are its own, 310 MB of Variant bytes (rooms 134, edges 166, doors 10). Deflated one by one they are 81 MB (rooms 40, edges 37,
doors 4), so the row file got `packed: "deflate"` per table (`<storage>/bake-model/switch/GAME-BINARY-FORMAT.md`, changed 2026-12-10).

After (branch perf/load-tables-by-row, 2026-12-10), the same script, one headless Godot:

| step | before ms | after ms | before static MB | after static MB |
|---|---|---|---|---|
| `BakedLayout.read` | 1541 | 951 | +946 | +947 |
| `BakedLayout.fill` | 4214 + 414 freeing | 3289 | +275, then -828 | -550 (each field's source freed as it decodes) |
| `BakedRooms.of` | 2763 | 124 | +1638 | +43 |
| `BakedEdges.of` | 9269 | 159 | +1759 | +61 |
| `BakedRooms.looks` | 197 | 0 | +3 | 0 |
| the stage | 18.4 s | 4.5 s | peak 5962 | peak 2575 |

The two row files together keep 104 MB of static memory (the target was under 0.3 GB; before 3.4 GB). What is left of the stage is the
layout: 4.2 s and 397 MB kept, the layout export's (FEAT.586).

One ledger run after (horizon_smoke alone, `INDEMMA_MEM_LEDGER=1`, the trial folder with the two new files; before: the table above):

| stage | rss MB before | rss MB after | static MB before | static MB after | at ms before | at ms after |
|---|---|---|---|---|---|---|
| load.land | 2227 | 2219 | 1645 | 1647 | 39979 | 8929 |
| load.layout | 8087 | 3503 | 5438 | 2145 | 78628 | 14015 |
| load.ground | 8087 | 3503 | 5444 | 2151 | 79505 | 14255 |
| load.edges | 8087 | 3565 | 5485 | 2192 | 80610 | 14646 |
| load.commit | 8153 | 3636 | 5656 | 2363 | 83006 | 15252 |
| test.end | 9119 (peak 9566) | 5573 | 7084 | 4014 | 142445 | 35742 |

The layout stage: 38.6 s and +5860 MB resident (+3793 MB static) before, 5.1 s and +1284 MB resident (+497 MB static) after. The whole
load ends at 3.6 GB resident (acceptance: under 5.3).

Who walked a whole table, and what each got:

| caller | walked | now |
|---|---|---|
| `BakedRooms.of` | kept the whole decoded table | holds a `WorldRows`; a value is read from one row decoded on demand (cache 4096 rows) |
| `BakedRooms.looks` (the load, `BakedFixture`, region_smoke) | a look of every room into a dictionary | `MapOverlay.looks` is a callable asked per room at `resolve()` |
| `BakedEdges.take` | `EdgeWay.from_dict` of every edge, two keys an edge | `record()` makes one `EdgeWay` from its row on demand (cache 4096) |
| `EdgeDoors.of_table` in `BakedEdges` | kept the whole door table | the row file's `doors` table, a face read on demand (the bake keeps `EdgeDoors` for its own JSON table) |
| `BakedEdges.exit_doors` | kept the whole table | the `exit_doors` table, read by field against the file's `exit_door` defaults |
| `BakedEdges.models` | a small dictionary | `head.models` |
| `SidePieces.of` (stage "edges") | asked every edge's record for its kind | `head.kinds`, one byte an edge with `head.kind_names` (`BakedEdges.kind_of`) |
| `BakedFixture` (bake side of a made-up map) | the edge table through `WorldPack.read` | the JSON itself, as the bake's steps read it |

The row files on disk: rooms.var 17 -> 40 MB, edges.var 9 -> 34 MB (rows deflated one by one).

Design (Fable, 2026-12-09): the JSON files and every bake stage stay as they are. The twin of rooms and of edges becomes
an index and one Variant-encoded byte blob per row, sparse against the defaults the readers already apply
(`BakedRooms.PLAIN`, `NO_EXIT`); `BakedRooms.row()` and `BakedEdges.record()` decode one row on demand behind a bounded
cache. `python3 -m bake.game_rows twin --all` rewrites the game's files without rerunning a stage; the world pack gets a new
name. The layout is decoded field by field, each field's source freed as it goes.

## Handoff / resume

Updated: 2026-12-10
Commit: branch perf/load-tables-by-row (pushed)
Implemented: `WorldRows` and `rows_file` (the row file, version 1, optional per-row deflate), `bake/game_defaults.py` (the defaults'
one owner, no imports), `bake/game_rows.py` (which files are row files and the shape of rooms.var and edges.var), the readers
converted, the layout's sources freed field by field, the fact `world.row_tables`, ADR 0310, the twins smoke over every row of
the world. After the review of 2026-12-10: a map without a bake folder reads `INDEMMA_UNBAKED` (`BakeFolder.of_map`, set by
tests/test_support.gd to `BakedFixture.unbaked_folder()`); no provider in `BakedRooms`; typed readers for every raw value a
caller converted; a refused rooms.var or edges.var fails the map load with `WorldRows`' sentence; the file's defaults read-only
at every depth; one list of the row files (`game_rows.FILES`; the encoder's `twin_all(folder, skip)` names none and its `twin`
and `check` commands are gone).
Validation: the named smokes and unittests on a trial folder (`MUME_WORLD_FINE`) holding the two new files, before the review's
changes; after them only the Python tests (no Godot was allowed during the landing). No quick gate yet.
Next action: a gate window from the coordinator on a trial folder; the landing is a package that bakes (below). A folder's files
are written again with `python3 -m bake.game_rows twin data/world/rooms.json.gz data/world/edges.json.gz`.
Stages `python3 -m bake.needs` names on this branch, all by code:

| Stage | Changed files in its code graph | Why they changed |
|---|---|---|
| census, settle | src/shared/map: bake_folder.gd, baked_layout.gd, edge_doors.gd, edge_way.gd, map_overlay.gd, world_pack.gd, world_rows.gd | shared readers: the layout's fill frees its sources, EdgeDoors answers from rows, EdgeWay fills from the file's defaults, the overlay's looks are a callable, the unbaked override, WorldPack's advice |
| edge_land, layout_rooms, ledges, ways | src/shared/map: bake_folder.gd, edge_doors.gd, map_overlay.gd, world_pack.gd, world_rows.gd | the same shared readers, without the two those steps do not load |
| edges | bake/edges/records.py, bake/game_defaults.py, bake/game_file.py, bake/game_rows.py, bake/godot_bytes.py, bake/godot_variant.py, bake/transform_edges.py | a new edge is made from the defaults' owner; the step writes edges.var through game_rows |
| rooms | bake/game_defaults.py, bake/game_file.py, bake/game_rows.py, bake/godot_bytes.py, bake/godot_variant.py, bake/transform_rooms.py | the step writes rooms.var through game_rows |
| world | bake/game_defaults.py, bake/game_file.py, bake/game_rows.py, bake/godot_bytes.py, bake/godot_variant.py, tools/world_bake.py | the manifest step writes every game file through game_rows |
| ground_owners, people, planes | bake/godot_bytes.py, bake/godot_variant.py | the twin writer was split once (its byte leaf moved out); they no longer hold the row file's encoder |

The row file's encoder has a module of its own (2026-12-10, agreed with the Bake reshaping session): `bake/game_file.py` holds the
native Variant encoder and its kinds (from feat/layout-pieces b9aec20168: Vector*, Rect2, Transform3D, Color, StringName, the
packed arrays, int and Vector keys), `rows_payload`, `rows_file`, `decode`, `read_file` and `write_file`; `bake/godot_variant.py`
keeps the plain twins; both import the leaf `bake/godot_bytes.py` (the one walk, the JSON kinds' bytes, the compressed file, the
rename into place), which imports only the standard library. `godot_variant` imports neither `game_file` nor `game_rows`
(tests/test_world_pack_twins.py). The `rows` fixture command moved to `python3 -m bake.game_rows rows [--packed] IN OUT`. Which
step's code graph holds which (`bake/manifest.py step_files`, plus the world step from `python3 -m bake.needs`):

| Stage | game_file (row-file encoder) | godot_variant (plain twins) | godot_bytes (leaf) |
|---|---|---|---|
| edges, rooms, world | yes | yes | yes |
| land, surface | yes (through tools/world_bake.py, as before: they held game_rows already) | yes | yes |
| ground_owners, people, planes | no | yes | yes |
| frame_land, frame_land_view, frame_storeys, frame_storeys_view, layout_rooms, paint, side_census, side_census_view, side_first, side_laid, side_models, side_plan, side_view | no | yes | yes |

The JSON outputs do not change by a byte; only rooms.var, edges.var and the manifest do. The leaf module took the room defaults and
the encoder's importers out of no stage (the edge step still holds the encoder through transform_edges.py, which writes edges.var).
An empty list would take two more things, neither in this ticket (the third, the row file's encoder in a module of its own, is done:
bake/game_file.py, below): the game's files written by one export step after the stages (FEAT.586), so no stage imports game_rows
or the encoder; and the bake's Godot steps not loading the game's readers (EdgeDoors, EdgeWay, MapOverlay, BakedLayout are shared
on purpose: one reader for the bake and the game).
Blockers / unverified: no Godot test has run on the last four commits. To run on the final commit: scripts_compile_smoke,
architecture_smoke, world_rows_smoke, world_pack_twins_smoke, baked_layout_smoke, baked_fixture_smoke, bake_folder_smoke,
edge_kinds_smoke, room_facts_drawn_smoke, bed_player_smoke, under_bridge_smoke, secret_owner_smoke, then one quick gate. About 60
fast tests read room rows of a made-up map that installs none: they get the bake's defaults from the empty row file in the
`INDEMMA_UNBAKED` folder; a tool script that is no test and bakes nothing gets the one said error and empty values. `EdgeDoors`
keeps its two sources (the bake's JSON table, the game's rows): taking the rows out leaves it used by the bake alone and
`WorldRows` by the game alone, which tests/test_bake_runtime_separate.py refuses, so it is no small change. Decoded rows are
read-only at their top level only (a deep seal on every decode costs the hot path). A checkout's own tests run on the store's old
files until the new pack is pushed (tests/run_all.sh restores the pack's files), so a gate needs the new pack or a trial folder
(`MUME_WORLD_FINE`). An `EdgeWay` is no longer one object for the session (the cache holds 4096): nothing was found comparing two
by identity, not proven.

### Closed 2026-12-16
The user, 2026-12-16: "Close all perf tickets, no images really possible." Landed and waiting for verification; closed on that word.
