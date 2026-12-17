---
id: "PERF.146"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.146 — A model swap re-bakes the world: bake steps key on the whole imported_pieces.json, not on what they read
## Goal and scope

Request: the user, 2026-12-17, about package bake1217w (FIX.562, one `"white_tower"` added to the small elven tower's
`entrance.looks` in data/props/imported_pieces.json, 86 min from start to landing): "Fix this. This is terrible and absolutely
stupid. We do know where the model is used, we do know what changes. There is no reason to do a complete bake."
Outcome: a change to one piece's record in data/props/imported_pieces.json wakes only the bake steps that read the changed part
of that record, and inside a woken step only the rooms or pieces that use that model are made again; the rest replays from the
piece store. Root fix in the read tracking, one owner, not a per-step exception list.
Depends on: none.
Constraints: ADR 0324 (runner reads), ADR 0355 (release step records); bake/shared/reads.py stays the one record of what a
computation read; no comments in code; tests guard rules, not map state.

Fact and owner: the piece catalogue data/props/imported_pieces.json (`tools/facts.py who data/props/imported_pieces.json`).

## Acceptance

- A change to one piece's `entrance.looks` (the FIX.562 change) wakes no step that does not read entrance looks: bake/needs.py
  and the release runner name only the steps that read that field, and steps 5, 7 and 8f are not among them unless they really
  read it (show which reader does if one does).
- A change to one piece's size or `gem` block wakes only the steps that read sizes or gem blocks, and inside them only the rooms
  that place that piece.
- A step that reads a field the view does not record cannot replay stale: reading a piece record outside the tracked loader is
  a recorded whole-file read (as today), never silently missed.
- Timing: the FIX.562 change replayed on the current world bakes in minutes, not 69 min (measured once, at the end).

## Validation

Fast: a Python test that records a step reading one piece's one field through the catalogue loader, changes another piece or
another field, and shows the step's record still holds; changing the read field moves it.
Deep: bake/needs.py on a tree with the FIX.562 change against the world before it lists only the readers of entrance looks;
one timed release replay at the end.

## Decisions and evidence

Evidence (storage/packages/bake1217w/land.log): runs woke "its data changed: data/props/imported_pieces.json" in 3l, 3, 3r,
6e, 8g, 8f, 8t; step 5 woke "its sources changed" because bake/bake_inputs.py INPUTS lists the whole file for its `gem` blocks
(line 64). Costs: 5 1528 s, 8f 927 s, 7 361 s, 8t 253 s, 6w 123 s, 8 124 s, 7s 119 s; whole bake 4135 s.
Today a step's record holds a sum of the whole file (step_folders._sources(), code_ran tables, reads "f" rows). The found
layer already records a view of a file ("v" reads, reads.viewed(), call_cache.file_sha(viewed=True)): proposed (Orga) to give
the piece catalogue the same kind of view, one loader that records which pieces and which fields a computation read and sums
only those, used by every reader (model_pool, building_size, gem_layout, socket_bed, curtain_walls, entrance_fronts,
door_models, side_takers, overlay_check, ways_census) and by bake_inputs for step 5.

2026-12-17, implementation (worker, Opus): one generic keyed-table view, per Orga's direction (the user's words: "we need a kind of data
adapter for the tables for every step, where they read the table. The adapter has to find the changes and produce a change set for this
step"). bake/shared/keyed_table.py: a JSON file whose rows sit under one key (TABLES: {file: rows key}; today only
data/props/imported_pieces.json -> "pieces") is read through load(), a read-only Mapping {row key: Row}; every access hands the part it
read, `<file>#<selector>` (`*` the row keys, `*.f.g` a column, `*.f.g:v` the rows whose list at f.g holds v, `k?` a row's presence,
`k`, `k.f`, `k.f.g` a row or a value), with its sum, to every recording running: bake/shared/reads.py (kind "v") and the code_ran data
channel (a step's tables, a memo's fill, a call cache entry, a task store entry). The file's own open runs as the machinery's, so it is
no whole-file read; an open() anywhere else still is one (tests/test_keyed_table.py proves both). data_sums.parted()/file_sha(),
reads._stamp()/digest(), code_ran.path_of()/tables_now() and step_folders.undeclared_data_reads() know a part; nothing else changed in
the record formats (a part is a name beside the files, with its own sum; no ',' or '=' in a selector, so the Kept state string holds it).
Readers moved: model_pool (records, pieces_of by `holding`, piece_storeys by `value`), door_models (pieces, pieces_of, family), building_size
(facts_of by the `path` column), gem_layout.pieces, socket_bed.gem_pieces (the `gem` column), overlay_check.imported_pieces (presence),
bake/tools/ways_census (row keys); curtain_walls, side_takers, entrance_fronts read the Table they are handed. A ratchet at 0
(tests/test_keyed_table.py) forbids any other bake module to name the file.
Whole-file keys removed: bake_inputs.VIEWED (= keyed_table.TABLES) stays in INPUTS (the bake's stamp still keys its bytes) but no step's
`sources` sum (step_folders._sources) and no NEEDS BAKE input difference (needs.differences) holds it: each step's record holds the parts it
read (needs.code_differences / ran_moved). The rows rooms, edges, layout_rooms, way_land and way_seat (bake/folders.json) no longer declare
the file: their transformers' Kept tables are what they recorded (tests/test_transform_edges.py now holds that a keyed table is never a
row's declared data).
What FIX.562 (6cc0c80734) moves, by every part of the catalogue (10174 parts summed before and after): `*.entrance.looks:white_tower`,
`*.entrance`, `*.entrance.looks`, and the `entrance` of ks2_tower_small_elven and entrance_stone_watchtower (the change moved the look from
one to the other). No reader reads the `*.entrance` column any more. So a Python step wakes only where its last run asked for the
white_tower pool (model_pool.pieces_of / door_models.pieces_of("white_tower")) or read one of those two pieces' entrance
(entrance_fronts.fit_of/near_fit of the piece it placed). Readers that do: door_models.entrance_model() names "white_tower" for
WHITE_TOWER_REGIONS, and its pool is asked by bake/edges (step 3), bake/room_rules/side_records (step 3r) and the planes stage's
building_fronts / entrance_fronts (bake.world_bake --planes-faces=all, step 5; step 7 resumes from fine_field and rereads the planes). So
steps 3, 3r and 5 most likely still wake for FIX.562 because they really read the changed pool; which of them did is in their next
records (the part names in done.json "data"), not provable without a run. Steps that read only sizes, gem blocks, paths or other looks
(3l, 6e, props, 6w, 8s, gem and curtain readers) no longer wake.
Not fixed here, Godot steps: 8g, 8f and 8t declare the whole file statically: manifest.gd_data() of their Godot reach, which includes every
autoload and boot script and so src/shared/map/imported_pieces.gd (`preload` of the file) and overlay_schema.gd. Whether far_tiles.gd ever
calls ImportedPieces at run time is not known from the reach. The follow-up is the same view on the Godot side: ImportedPieces.all() as the
one Godot reader, recording the parts it hands out into the step's record (a file the step runner takes into done.json "data" as parts),
and the file then left out of gd_data(); without it 8f/8g/8t still wake on any catalogue edit.
Per room inside a woken step: no. (1) The piece-store transformers (bake/inputs/transform.py run(): 3, 3r, 3l) redo EVERY call when
code_ran.Kept is not fresh, and any table change makes it not fresh (Kept.data_current); the per-room wake (read_changes, T.wakes) runs
only for moved input pieces. (2) 8t (bake/room_tiles/produce.py proof()) puts data_state(manifest.step_data(STEP)) in its global key, so
a data change redoes every room's tile. (3) Step 5's world bake replays from its call caches and task stores, which are keyed by the parts
each call read, so a cached call that did not read the changed part hits; the stages themselves are whole-map. The fix, the next slice:
record the parts per call (per room) in the transformer (a Run per call, its tables kept with the call's `made` rows) and wake only the
calls whose recorded parts moved; the room list then comes from what the last run recorded, never from a hand rule.
How the other shared tables plug in (follow-up): data/overlays/found.json is already a view (found_layer.load() -> view(), one sum for
all of `rooms`/`spaces`); registering it as a keyed table needs found_layer's view rows exposed as Tables (rows `rooms`, `spaces`, keyed by
room/space id) with its readers taking parts (a room's facts, a space's rooms), and its INPUTS entry moved to VIEWED. data/props/rules.json
and the count bands (bake/shared/count_bands.py's table) plug in the same way: a TABLES row naming the key their rows sit under, their
readers moved onto load(), their row declarations in bake/folders.json removed. Splitting files on disk is not needed.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: see the branch perf/146-piece-views
Implemented: bake/shared/keyed_table.py and its plumbing (data_sums, reads, code_ran, step_folders, bake_inputs.VIEWED, needs); every
Python bake reader of data/props/imported_pieces.json moved onto it; the file left out of five rows' declared data.
Validation: tests/test_keyed_table.py (9 tests: a step holds until the field it read moves; a look added moves that look's pool alone; a
nested field alone; row keys; plain dicts read alike; an open() elsewhere is a whole-file read; a missing file keyed by its absence; NEEDS
BAKE leaves a viewed table to the records; ratchet). Ran: test_found_layer_sum, code_ran, runner_reads, reads_created, settle_reads,
bake_needs, bake_input_reads, bake_inputs_contract, call_cache, overlay_check, entrance_fronts, building_size, model_pool, gems,
curtain_walls, socket_bed, gate_not_towers, town_houses, data_not_code, gem_layout, gem_nodes, gem_fronts, bridge_one_owner,
step_folders, transform_edges, store_reads, bake_import_contracts, step_code, code_sets: all pass but
test_side_takers TestKitWall (assets/wallkits/*.glb not pulled in this worktree; not touched by the change).
Next action: the coordinator's next bake with this branch: read steps 3/3r/5's done.json "data" for `#` parts and the wake reasons
(expect 3l, 6e, props, 6w, 8s no longer woken by a catalogue edit); then the per-call record in the transformers and the Godot-side view
(Decisions above); then time the FIX.562-sized replay.
Blockers / unverified: no bake run (workers do not bake): which steps a real catalogue edit wakes is shown by parts and readers, not by a
run; Godot steps 8f/8g/8t still key the whole file; per-room replay inside a woken step not done.
