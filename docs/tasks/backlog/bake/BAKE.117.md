---
id: "BAKE.117"
kind: "bake"
status: "done"
priority: "P1"
area: "perf"
renamed_from: ["PERF.146"]
owner: "unassigned"
verification: {"test": "tests/test_keyed_table.py passes; part_wakes_proof on the next release record wakes no whole step for FIX.562"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_keyed_table"
deep_check: "python3 -m bake.tools.part_wakes_proof --rev 6cc0c80734 --record data/world/manifest.json after the next bake"
implementers: ["2f38e15c-1f93-4e48-81cd-b178ea3db05b"]
landed: "9305a8a0ddd6 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# BAKE.117 — A model swap re-bakes the world: bake steps key on the whole imported_pieces.json, not on what they read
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
tests/test_keyed_table.py holds it, and that a step writing the bake's record of its inputs (bake_inputs.input_sums()) is keyed
by no whole table.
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
calls ImportedPieces at run time is not known from the reach. The follow-up is the same view on the Godot side: ImportedPieces as the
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
2026-12-17, second slice (worker, Opus): the per-room change set from what the last run recorded. A part read while a room is open
(bake/room_rules/room_facts/reads.py `_STACK`) is touched on that room's reads like a room token (code_ran._handed -> _parts_read), so
the step's reads index (rooms: room_fact_reads; edges: edge_reads and edge_fact) keeps which rooms read which part. A part read outside
any room (world_of, prepare, a kit table) goes to code_ran.loose_parts(), around compute in bake/inputs/transform.py run(), and is kept
in the store's meta as `loose:<step>` (store.loose()/set_loose(), dropped by forget()). code_ran.Kept.parts holds the moved tables when
the code is current and every moved table is a part (no whole file, no UNKNOWN). transform.moved_parts() returns them only when the
step declares indexes (Step.PARTS), the stored loose set exists and is disjoint from them, and every part has a reader in one of those
indexes; then the run is partial: the moved parts join the change set as (PART, name) and the step's own wakes() turn them into rooms
(transform_rooms.wakes, transform_edges.tokens_of / per_room.token_of; per_room.FACTS re-asks the facts that read them). Anything else
is a whole run, as before. Steps 3 (edges) and 3r (rooms) declare PARTS. 3l (layout_rooms) does not: its solver lays out the whole
map in one call (solve.lay_out), so a moved part it read is a whole run by construction; it reads only door_models through
layout_py/map_buildings.py, and after the first slice it wakes only when those parts move. Caches checked: the readers use
code_ran.memo and room_facts reads.memo, both of which give their recorded reads again on a hit; no lru_cache in a part reader.
Proof (bake/tools/part_wakes_proof.py, no bake): it replays FIX.562 (6cc0c80734 against its parent) through the release record
data/world/manifest.json and the store's reads indexes:

    PROOF change set of data/props/imported_pieces.json at 6cc0c80734 (9 parts):
      #*.entrance  #*.entrance.looks  #*.entrance.looks:white_tower
      #entrance_stone_watchtower  #entrance_stone_watchtower.entrance  #entrance_stone_watchtower.entrance.looks
      #ks2_tower_small_elven  #ks2_tower_small_elven.entrance  #ks2_tower_small_elven.entrance.looks
    PROOF steps woken by the record data/world/manifest.json: 15 of 30
      3 3l 3r 5 6e 6w 7 7k 7p 7s 8 8f 8g 8s 8t   whole: its record holds the whole file
    PROOF 3 (edges): the store's reads hold no part (kept before PERF.146): rooms not known until one run records them
    PROOF 3r (rooms): the store's reads hold no part (kept before PERF.146): rooms not known until one run records them

The record and the store were written before this branch, so the replay shows today's 15 whole wakes; the same tool run after the
next bake with this branch prints the parts each step recorded, the steps the change wakes, and the rooms 3 and 3r make again.
2026-12-17, third slice (worker, Opus): the Godot steps. src/shared/map/imported_pieces.gd is the one Godot reader of the catalogue:
names(), has(), row(), value(), column(), rows() hand out parts by the keyed-table selectors and, when the running SceneTree is a bake
step (bake/steps/bake_step.gd table_read()), name each part to it; the step writes them at done() to `parts_<pid>.txt` in the folder
MUME_TABLE_PARTS names (a step that read parts with no folder fails). NatureKit.imported_pieces(), OverlaySchema's copy and every
whole-catalogue reader in src/, tools/ and tests/ moved onto it. manifest.gd_data() leaves out a table whose recorder
(keyed_table.RECORDERS) is in the reach, so 8f, 8g and 8t no longer declare the file. The Python runners pass the folder
(keyed_table.godot_env()) and hand the parts read (godot_parts(), hand()) inside their record: 8f in far_levels.run() within its
TileRecords span, 8g in far_rasters.harness(); 8t keeps the parts its runs read as kinds.FILE "parts" and folds their sums now into
its data key (produce.step_data()), so a moved part it read re-runs it and any other edit does not. 8t is step-level, not per room:
its producer caches kit tables across rooms (NatureKit, room_ways_builder), so a room's own parts are not known.
Step 5 (2026-12-17): it already keys on the parts it read, not the file. Its gem readers (sockets/socket_bed.gem_pieces() and
gem_layout.pieces()) load through keyed_table, and step_folders._sources() drops bake_inputs.VIEWED from the sums it keys on, so the
INPUTS row for the catalogue ("solve") feeds only the bake stamp, the manifest's input list and the gate's trigger paths, never a step's
sources key. Step 5's record therefore holds `data/props/imported_pieces.json#<piece>.gem` parts and wakes only when one of them moves.
"Step 5 still wakes whole" in the earlier handoff was stale: the bake1217w evidence predates the VIEWED filter. The INPUTS row stays
(removing it would drop the catalogue from the stamp and the gate's paths). tests/test_keyed_table.py
test_the_world_bake_is_keyed_by_the_gem_blocks_it_read_never_the_whole_file proves both: step 5's sources name no VIEWED table, and
another piece's width or the same piece's width holds while its gem size moves. Per room inside step 5 is not done: its stages
(planes, faces, field) are whole-map; it replays through call caches and task stores keyed by the parts each call read, and no piece
store replays by room, so per room there would be a new store, not a small change.
A lost parts file (re-review R1, 2026-12-17): keyed_table.godot_parts(folder, runs) now needs one parts file per Godot run and raises
PartsLost otherwise, so a run that wrote none fails its step (8f marks the draw failed, 8g and 8t exit) instead of keying "read nothing";
godot_env() clears parts files an earlier run left. tools/headless_gpu_run.sh forces status 0 when the --done line was seen and Godot
then hung in quit() for 20 s, a Godot 4.7.2 quit() hang workaround; 8f's done line was far_tiles' own tile line, printed before
done() checked script errors and wrote the parts. bake_step.done() now prints DONE_LINE only after both pass, and far_levels.HARNESS_DONE
waits for it, so the forced 0 follows only a run whose checks passed and whose parts were written. The 8f proof below reran with it.
MUME_TABLE_PARTS end to end, headless, small (2026-12-17). 8f: far_levels.GodotDraw.run() through tools/godot_slot.sh and
tools/headless_gpu_run.sh with no tiles (a driver run, so no reads expected); the folder reached far_tiles.gd and its done() wrote the
file:

    Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 3060 Ti
    PROOF 8f parts folder: <scratch>/tmpalr5l6rv/parts files: ['parts_3220258.txt']
    PROOF 8f parts_3220258.txt 0 parts []
    PROOF 8f godot_parts(): 0

8t: one shard, produce.shard_command(map, folder, stamps, 0, 400) with keyed_table.godot_env():

    room_tiles: 75 rooms seen, 178 families produced in 2.5 s (the map read in 2.2 s), shard 0/400
    PROOF 8t parts files: ['parts_3226680.txt']
    PROOF 8t godot_parts(): 56 parts, e.g. ['data/props/imported_pieces.json#lcplants_reed_clump_c',
      'data/props/imported_pieces.json#m1121_bracken', 'data/props/imported_pieces.json#m1121_dead_leaning', ...]

Proof rerun (the record still predates the branch, so it prints the same 15 whole wakes until a bake with this branch writes one):

    PROOF steps woken by the record data/world/manifest.json: 15 of 30
      3 3l 3r 5 6e 6w 7 7k 7p 7s 8 8f 8g 8s 8t   whole: its record holds the whole file
    PROOF 3 (edges): the store's reads hold no part (kept before PERF.146): rooms not known until one run records them
    PROOF 3r (rooms): the store's reads hold no part (kept before PERF.146): rooms not known until one run records them

2026-12-19, fourth slice (worker, Opus; branch claude/fix-1287-perf-146-4be020): the earlier slices landed (3092dc2466, bake1218b).
The proof on the first release record written with them (data/world/manifest.json at bbf69c3a8e):

    PROOF steps woken by the record data/world/manifest.json: 3 of 32
      3    parts: *.entrance.looks:white_tower
      5    whole: its record holds the whole file
      7    whole: its record holds the whole file

Step 3 wakes by the part it really read (the white_tower pool, door_models.entrance_model()). Steps 5 and 7 held ('f',
imported_pieces.json) and ('s', ..., 'file 381766'): world_bake's last act, bake_inputs.write() -> input_sums(), is
code_ran.for_caller, so its sums of every INPUTS file were the world bake's own reads (also the --snapshots calls, world_bake.py
329/430). Fix: input_sums() sums a VIEWED table's bytes through data_sums.file_sha() (a machinery read, under _MAKING) before any stat; first
put in keyed_table.bytes_sum(), then moved into the runner modules, because keyed_table.py is in every step's code set and the gate
asked for a 16-step bake. Same value as before (no stamp or manifest key churn); no step's
record holds the whole file. Test: tests/test_keyed_table.py ReadParts.test_the_bake_s_record_of_its_inputs_keys_no_step_by_a_whole_table
(fails with the old for_caller sum, checked by the reviewer). Review (fresh Opus): PASS WITH NITS (bytes_sum a thin wrapper: removed by the move). Reviewer note, not this ticket: step 5 records every other INPUTS file whole through the
same write; its sources key already holds all INPUTS but VIEWED, so it wakes on nothing more.

## Handoff / resume

Updated: 2026-12-19 CET
Commit: branch claude/fix-1287-perf-146-4be020 (with FIX.1287's proof)
Done: all four slices; steps 5 and 7 no longer key on the whole catalogue through the bake's record of its inputs.
Validation: tests/test_keyed_table.py (19 ok); reviewer ran test_bake_needs, test_bake_snapshots.
Next action: after the next bake, `python3 -m bake.tools.part_wakes_proof --rev 6cc0c80734 --record data/world/manifest.json` must
list no whole step; then time one replay of the FIX.562 change (acceptance's timing line).
Blockers / unverified: no bake since this fix, so the record still shows 5 and 7 whole; the timing line is unmeasured; 8t and step 5
are step-level inside (see above).

## Independent review

Reviewer: Claude (indemma-reviewer), 2026-12-17. Judged SHA: ff1f9bcbab. That is older than what landed: the landed commit 9305a8a0dd was made on top of it. Verdict: LAND, after two rounds with HOLD. A fresh Opus review of the later branch at 9305a8a0dd says "PASS WITH NITS (nit fixed)" (status board, message d99912a1913f, 2026-12-19). Original: <storage>/reviews/claude/perf-146-piece-views.md.

## Found 2026-12-21: three steps still follow the whole file

The rows layout_rooms (3l), edge_land (6e) and layout (8) of bake/folders.json still name data/props/imported_pieces.json whole. A whole-file name counts beside the parts a run recorded, so any change of the file still wakes these three. PERF.173 takes the names out, together with the same adapter for the prop rules.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
