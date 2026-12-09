---
id: "PERF.83"
kind: "perf"
status: "open"
priority: "P0"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.83 — The baked room and edge tables cost 3.7 GB in the game: rows read on demand
## Goal and scope

The user, 2026-12-09: "Why do they peak at 10? Why is the game MUCH slower then it used to be on the laptop, dammit. We did
like 20 perf tickets, which supposedly should have sped it up".

The game's baked-layout load stage (`BakedMapLoad`, stage "layout") takes +5.9 GB resident and 39 s since the game reads
the baked layout (ADR 0266). Cause, measured: the baked tables are held as JSON-shaped Variant trees. Fix: a room row and
an edge record are read one at a time, on demand; the layout is decoded without a second whole copy.

Owned paths: `bake/godot_variant.py` (the twins' writer), `src/shared/map/world_pack.gd`, `src/runtime/map/baked_rooms.gd`,
`src/runtime/map/baked_edges.gd`, `src/shared/map/edge_way.gd`, `src/shared/map/baked_layout.gd`,
`src/runtime/app/baked_map_load.gd`, `tests/world_pack_twins_smoke.gd`. ADR 0262 (the twins) gets a successor for the two
row tables.

Fact and owner: the binary twin's shape, owner `bake/godot_variant.py` with `WorldPack` its one reader (`tools/facts.py who`).

## Acceptance

- After the "layout" stage the game's static memory is at most 0.6 GB above the stage before it (now +3.8 GB), measured
  with `INDEMMA_MEM_LEDGER=1`; a whole-world load ends under 5.3 GB resident.
- The stage's time is named per step before and after, and no step walks every room or every edge at load.
- No reader keeps a whole decoded room or edge table; a contract check forbids `WorldPack.read` / `cached` of the two
  row tables outside their one reader.
- What a room or an edge answers is unchanged (the twins smoke holds every decoded row equal to its JSON row).

## Validation

`<storage>/tmp/perf5859/var_cost.gd` (static memory per file read) before and after; one ledger run of an app map test;
`tests/world_pack_twins_smoke.gd`, `tests/test_world_pack_twins.py`, the baked rooms and edges smokes; quick gate.

## Decisions and evidence

One ledger run (horizon_smoke alone, land/huntbake 31576c6f13), `<storage>/tmp/perf5859/NOTES.md`:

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

The stage's steps, one headless Godot, nothing else in it (`<storage>/tmp/perf83/stage_time.gd`, main 0cd402ba17, 2026-12-10, a quiet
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

Design (Fable, 2026-12-09): the JSON files and every bake stage stay as they are. The twin of rooms and of edges becomes
an index and one Variant-encoded byte blob per row, sparse against the defaults the readers already apply
(`BakedRooms.PLAIN`, `NO_EXIT`); `BakedRooms.row()` and `BakedEdges.record()` decode one row on demand behind a bounded
cache. `python3 -m bake.godot_variant twin --all` rewrites the twins without rerunning a stage; the world pack gets a new
name. The layout is decoded field by field, each field's source freed as it goes.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: the cause measured, the design
Validation: none
Next action: time the stage's steps, then build
Blockers / unverified: the format agreed with the Bake reshaping session (asked 2026-12-09)
