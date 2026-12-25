---
id: "PERF.168"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Heap and map stage before and after, every room equal to the seed"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "A test over every room of the shipped map"
deep_check: "The next shared bake and the map tests"
worker_size: "large"
implementers: ["322bf818-f7b5-4065-90c1-64f059a67986", "4f4a5afe-0022-41a6-8fa0-daefc59ac77b", "Claude fixer PERF.168", "a536ce7e-3d90-481f-becc-8c64663e9101", "worker-fixer-PERF.168-16169cfb", "worker-fixer-PERF.168-a91bff25", "worker-fixer-PERF.168-f385f1c5"]
landed: "725d1e55eda9 2026-12-24"
review: {"reviewer": "sonnet-reviewer", "model": "sonnet", "day": "2026-12-23", "sha": "3c41f5e466cf", "verdict": "land", "check": ["room_table_smoke", "room_table_parts_smoke", "test_map_table.py", "test_room_table_readers.py"], "measured": "map stage 497/525 to 378/348 ms and load peak 400 to 75 MB against main 89cca6448a", "remaining": "Needs a bake (step 8m) and the landing gate; topic lines (six tips, Mobile East of Bree walk, hand check) are outside this slice; map.var carries no rules version (manual rerun of 8m after a parser or door-rule change, a bake reruns it); the _far_held fix has no deterministic test", "source": "<storage>/perf/world-store-1221/perf168/review-land.md", "topic": {}, "recorded_by": "worker-reviewer-PERF.168-3d6bddbe", "landed": "725d1e55eda9 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.168 — The room table as one packed file behind the typed readers (ADR world store, step 2)

## Goal and scope

Request: the user, 2026-12-21: "May we invent a nice optimal in memory structure for the world storage? Which would profit all access types we have?", then on the study: "Ok, this may be done, centralized room data. File a ticket, add to the track, start a subsession implementing it".
Design: [ADR 0453](../../../adr/archive/0453-the-world-lives-in-packed-columns-and-shared-records-behind-the-typed.md). Study and logs: `<storage>/perf/world-store-1221/STUDY.md`; prototype on `poc/world-store-1221`, `tools/poc_world` (never to land).
Outcome: the map's rooms, exits and texts are one packed file the bake exports, read behind `MapCatalogue`'s typed functions; `MapCatalogue.rooms` and `cells` as dictionaries are gone. Measured in the study: 475 MB of heap to 21 MB, 30,057 of 30,057 rooms rebuilt equal, one fact by text id 4,253 to 68-458 ns.
Depends on: PERF.167 (the pattern).
Constraints: ADR 0265 (the seed in `data/map/` stays the source), ADR 0310 (row files; packed files have one writer in the bake), ADR 0328 (exporters write files last), ADR 0140 (workers do not bake). Room numbers live in the file and in memory only, never in a bake key.
Known: about 75 direct readers of `rooms[...]` in `src/`, most ask a name, a server id or the exits; one writer, `src/runtime/demo/demo_stage.gd:98`. `ExitRule.of_room(catalogue.rooms, ...)` takes the whole table at 18 or more sites. The editor and tests make catalogues of their own.
To settle first: what a development checkout reads after an edit of the seed text, before a bake.

Fact and owner: run `tools/facts.py who map_catalogue.gd`; the file's shape gets a row beside `world.row_tables`.

## Acceptance

- Every room of the shipped map answers the same through the typed functions as the seed text says.
- A contract check forbids reading the table directly (ratchet to 0).
- A one-room edit of the seed re-bakes what it does today, no more.
- Heap and the start's `map` stage before and after, written here.

## Validation

- Fast: a test over the whole shipped map, `architecture_smoke`.
- Deep: the coordinator's next shared bake; the map tests.

## Decisions and evidence

- The mechanical move of the readers suits a Sonnet worker once the typed functions stand; the file, the bake step and the functions are the Opus part.

### Design (part 1, 2026-12-22, reviewed: go, with the changes under "Review outcome")

Measured on the seed with Python, no Godot: 30,057 rooms hold 3,248 distinct exit sets, 1,592 exit shapes, 4,853 distinct sets of short fields, 15,893 names and 11.2 MB of distinct texts; every one of 85,646 targets is a room of the map. `map_seed.read` takes 2.0 s, the sha256 of the 20 MB seed 21 ms (warm). Scripts: `<storage>/perf/world-store-1221/perf168/`.
Correction to the scope: a text count finds far more than 75 readers, about 540 uses of `.rooms` on a map in `src/`, 420 in `tools/found_gd`, 340 in other tools and 790 in tests. So the class below keeps the calls that can keep their text.

**(a) The file and the table.** `RoomTable` (`src/shared/map/room_table.gd`) is the one holder; `MapCatalogue.rooms` and `MapLayout.rooms` become that object. `cells` and `server_ids` go.
- Columns, one entry a room: id, server id, x, y, z, name number, field-record number, exit-set number, first target slot, and the text numbers of description, contents, note and fingerprint (-1: absent).
- Shared records, read-only at every depth: field records (area, terrain, mobflag and the other short fields, key to values), exit shapes (flags, door_flags, door_name, fields, map_door), exit sets (direction to shape). A room's `exits(id)` is its shared set, so nothing is allocated or rebuilt. An exit's rooms are not in the shape: they are a range in one target list.
- Texts: names once each as strings; description, contents, note and fingerprint as UTF-8 in one byte blob, decoded when asked.
- Indexes: sorted cell keys and sorted server ids, each with its room number. Every id mentioned gets a number, so a target may be named before its room is added. Room ids stay strings (tests use words), id to number is one dictionary.
- Head: format, version, the seed's hash (MapCatalogue.source_hash's formula), the map version and the markers.
- Written as `map.var` by a new last-stage exporter, step `8m`, module `bake/rooms/map_table.py` (not `bake/shared`, which would wake other steps), through `game_file.encode`. Its only input is the seed; it is a release file read by 9, 10 and 11 alone.
- One-room edit: no other step reads `map.var` or a room number, so no key of today's steps changes. The edit adds this step's own run, about 2 s to read the seed plus the packing (to be measured). It writes nothing when the bytes are equal. Landing the change itself wakes the Godot steps once, because their scripts change.

**(b) After an edit of the seed, before a bake.** The seed text wins, as today. `load_map` hashes the seed (it already does) and takes `map.var` from the bake folder only when the file's seed hash is equal; otherwise `MapSeed` parses the text and `RoomTable` packs it. The bake's Godot steps have no `map.var` in their folder and take the text path too, so they gain no new input. The rest of the world stays that of the last bake, as today. Nothing changes for the user, so this is not a question for the user. The start says which source it took.

**(c) Tests and the demo stage.** `index_room(record)` stays and packs one record into the same table. Edits become `set_exit`, `drop_exit`, `set_field`, `set_name`, `set_server`; an edited room gets new ranges and record numbers, shared records are never written. Two packers exist (Python for the file, GDScript for text, tests and demo); a test over every room of the shipped map and the parity fixture hold them equal. The game itself never edits the table in play: `demo_stage.gd` is the only writer in `src/`.

**(d) Functions and callers** (counts are text matches, rounded by regex, `src` / `found_gd` / other tools / tests):
| Function on RoomTable | Replaces | Callers |
|---|---|---|
| `has`, `size`, `is_empty` | the same words | text unchanged: has 332 / 183 / 98 / 167 |
| `ExitRule.of_room(rooms, id, dir)` | the same, typed RoomTable | text unchanged: 65 / 77 / 51 / 58 |
| `exits_of(id)` on MapCatalogue (Discovery's filter) | the same | text unchanged: 40 / 59 / 11 / 33 |
| `ids()` | `for id in rooms`, `keys()` | loops 7 / 29 / 47 / 161, keys and values 7 / 6 / 22 / 43 |
| `name_of(id)` | `rooms[id]["name"]` | 38 / 36 / 70 / 91 |
| `server_of(id)` | `["server_id"]` | 24 / 0 / 9 / 12 |
| `exits(id)` | `rooms[id]["exits"]` | 24 / 46 / 10 / 84 |
| `outgoing(id, dir)` | `entry["outgoing"]` | about 15 in src, 55 in tools |
| `field`, `values`, `fields` | `rooms[id]["fields"]` | 4 / 13 / 1 / 8 |
| `cell_of(id)` | `["map_position_enu"]` | 4 / 2 / 7 / 0 |
| `rooms_at(cell)`, `has_cell` | `cells` | 6 / 9 / 0 / 13 |
| `by_server(server)`, `servers()` | `server_ids` | 19 / 4 / 4 / 23 |
| by hand | a whole record in a variable | 19 / 17 / 14 / 12 |
| the setters of (c) | writes | about 1 / 0 / 2 / 170 |
`MapLayout._world_cells` stays the layout's own index: from the baked layout in the game, built from the table for an unbaked map.
Risk: a reader left on `entry.get("outgoing", [])` would silently get an empty list. A facts row for the table forbids `"outgoing"` outside MapSeed, RoomTable and the made-up maps of tests, and `rooms[`, `.rooms.get(`, `.cells` and `.server_ids` of a map (0 allowed).

**(e) Commits.** 1: RoomTable's functions over today's dictionaries, as `table` on MapCatalogue and MapLayout. 2: the readers move, tree green after each folder (src, found_gd, tools, tests), `outgoing` first and by hand. 3: the packed inside, the dictionaries deleted, `table` renamed to `rooms`, the all-rooms test. 4: `map_table.py`, step 8m, loading the file, the parity test. 5: the facts row, contract check, docs.

Not known yet: heap and `map` stage after the change, step 8m's run time, the packed size on disk.

### Review outcome (Opus, 2026-12-22): go, with changes

Full text with file and line: `<storage>/perf/world-store-1221/perf168/review.md`. It confirms that no existing bake key changes, that (b) is right for the bake, a checkout, a release and a stale store pull, and that the counts hold to about 20 percent, except loops over the table in `src` (24, not 7). Where this list differs from the design above, this list holds.

Must be in the build:
- **Discovery.** `outgoing` on the table is unfiltered. MapCatalogue gets a filtered one beside `exits_of`; an entry that came from `exits_of` moves to that one. Otherwise an unfound secret exit would show its target. Test it with an unfound secret exit.
- **Numbers.** A room takes its number when it is added, not when it is first mentioned; an unresolved target is held apart. `ids()` and `rooms_at` keep the order added. `has` and `size` count real rooms only.
- **Whole-table users.** `tools/lib/baked_fixture.gd:651` writes the table as JSON and needs a room as a record, for the fixture only. The table needs a sealed state in place of `make_read_only()` (`layout_pipeline.gd:139`, `tests/readonly_world.gd`). `layout_pipeline_smoke` needs another equality. Three tests assign literal tables. `finish_doors` must write new exit-set numbers.
- **Step 8m is declared** in `manifest.py` OUTPUTS, `.gitignore`, `RELEASE_FILES`, `release.sh`, `folders.json`, `docs/current/bake-steps.md` and the recipe tests.

Taken as well:
- The property keeps the name `room_table` and `rooms` is deleted, so a forgotten `rooms[id]` should fail to compile (not tried in Godot). The "text unchanged" callers then need one mechanical edit.
- `fields(id)` is dropped: without the long texts it would silently lose `description`. `values` and `field` answer every key. `cell_of` is called `coordinate`.
- The file's head also carries a rules version, for changes of the door rule or the parser. A check asserts that the placed file matches the shipped seed and is the source used.
- Step 8m builds on `bake/layout_py/map_catalogue.py`, which already has the seed hash's formula. The text path packs file by file.
- `RULES_CODE` is set in the commits that touch `RulesHash.SOURCES`; `RULES_VERSION` stays.
- All commits land together: a changed script makes step 8t redo every room.
- ADR 0464 point 11 needs an exception for the GDScript packer.
- Heap can be measured after commit 3, before the file is built; the file then has to earn only the `map` stage.

## Round on de3a8f09d9 against main 89cca6448a (2026-12-23)

Logs: `<storage>/perf/world-store-1221/perf168/run8` (ours, with `map.var` and from the seed's text) and `main1` (the same five on main). FAIL, FAILED CHECK, ERROR and summary lines compared with paths, node numbers and timings normalised.

| Check | main | ours, `map.var` | ours, seed text | Lines red only on ours |
|---|---|---|---|---|
| buildings | red | red | red | none |
| local_spaces | red | red | red | `the map: beside differs from the grid for 99204 rooms, first 0` (both ways) |
| overlay_keys | red | red | red | none |
| room_entrances | green | red | red | 6 x `At 10140 (side door) the window holds space:<name>, which no room it holds wants` (darkbottom-ravine, dirty-hollow, mossy-den, pitch-black-squalor, a-deep-hole, dark-hole; both ways) |
| small_town | red | red | red | none |

The engine error `index_count >= index_array_len` in local_spaces shows 3 times fewer in the `map.var` run than on main, and as often as on main in the text run.

Heap, peak and map stage, two runs each (`main1/measure*.log` with `rt_measure_old.gd`, `run8/*measure*.log` with `rt_measure.gd`; 30,057 rooms):

| | map stage ms | heap MB | peak MB |
|---|---|---|---|
| before (main) | 497 / 525 | 375.9 / 375.9 | 400.2 / 398.5 |
| after, `map.var` | 264 / 197 | 48.1 / 48.1 | 73.1 / 73.1 |
| after, seed text (checkout before a bake) | 1545 / 1514 | 49.9 / 49.9 | 210.9 / 210.9 |

Terrain of every room: 31.6 / 30.3 ms before, 3.6 / 3.7 after (`map.var`). Every exit: 172.9 / 174.3 ms before asked by id, 49.5 / 50.8 after asked by number, so not the same question.

### The two reds of ours, fixed in 5aac14c58d (2026-12-23)

- local_spaces: `rooms_at` returned a new array at every call, so `layout.beside` allocated each time and no longer answered with the grid's own list, which the test asks. The table now keeps one read-only array a cell, as main's grid did. After it the only FAIL line is White Square's, also on main, with main's 7274 checks.
- room_entrances: a race. The unchanged test failed 1 run in 3 on de3a8f09d9 plus the cell fix. `sync_spaces` built roots for far spaces without recording them in `_far_held`, so `follow_far` never released them. main has the same code; why main's one run did not meet it is not shown. After the fix 6 of 6 runs green.
- Cost of the cell arrays, two runs each: heap 48.1 to 53.2 MB and peak 73.1 to 75.0 with `map.var` (map stage 263 / 221 ms), heap 49.9 to 54.9 MB from the seed's text (1568 / 1562 ms).
- Green on the tree: scripts_compile, room_table, room_table_parts, presentation, room_entrances. Logs: `<storage>/perf/world-store-1221/perf168/fix1223/`.
- Next: merge origin/main (497 commits ahead at de3a8f09d9's tip), Python tests, then hold the full round until Performance says.

### Merge of main, text only, 37454b5698 (2026-12-23)

Resolved by hand, main's side with the table calls in it: `camera_controller.gd`, `room_dossier.gd`, `building_front.gd` (main dropped the town gate), `lava_smoke.gd`, `map_smoke.gd`, `travel_zoom_smoke.gd`, `building_fronts_census.gd`, `frame_cost_probe.gd`. Deleted as on main: `live_play_driver.gd`, `found_live_area_smoke.gd`. Readers main gained, moved to the table: `inspector.gd`, `inspector_attach.gd`, `quick_places.gd`, `client_windows_capture.gd`. `merge_apply.py` was for the 13:00 package and was not used. `RULES_CODE` stands (main changed none of `RulesHash.SOURCES`). Python: the 41 landing modules, 563 tests, 7 skipped, green; no Godot on the merged tree.

### Who takes the seed text path, and where the time goes (measured on the pre-merge tree, one run of two passes)

- A release reads `map.var` (step 8m, in the release files). Not run: an exported build.
- The text path is taken by: a checkout whose seed changed after its last bake, the user's own included, until the next bake (main changed `data/map` in 2 commits since 2026-12-09); `--map=` or `#loadmap` with another folder (Developer); the bake's own Godot steps, which have no `map.var` in their folder; tests and tools run without one.
- About 1.45 s: read and hash 40 ms, parse in batches of 16 files 500-515 ms (all 70 at once: 260-270 ms; the batches hold the peak down), packing rooms into the table 775-795 ms, settle and doors 75 ms, fingerprints 16 ms. So against main's 0.5 s: about 0.25 s from the batches, the rest from packing in GDScript.

Performance, 2026-12-23 (board 38a6f8a583a4): accepted, not cut: about 1 s once at the start, only in a checkout between a map change and the next bake, never in a release. No second packer for it. To go into the hand-over with these numbers.

### The full round on 6c5a7c23ff and main 4b3e586670 (2026-12-23)

138 of 138 items (`<storage>/perf/world-store-1221/perf168/run9`), bake2 world pulled. Red both ways: buildings, local_spaces, overlay_keys, room_tiles, room_windows. The five on main alone (`main2/`): buildings, local_spaces, overlay_keys and room_windows show the same ERROR lines, so they are not ours; room_tiles is green on main and was ours (two FAILs, `local dressing keeps its inputs when the room moves`). Cause: the table's cell lists were `Array[String]` where main's grid held plain `Array`, so `layout.beside` answered with a different type by path and the dressing stamp, which hashes the serialised input, changed with it. Found dry run: 0 changes.

Map stage and peak, two runs each, 30,057 rooms:

| | map stage ms | peak MB | heap MB |
|---|---|---|---|
| main before (89cca6448a) | 497 / 525 | 400.2 / 398.5 | 375.9 |
| this branch, `map.var` (run9) | 378 / 348 | 75.0 | 53.2 |
| this branch, seed text (run9) | 1487 / 1480 | 219.9 / 213.2 | 54.9 |

So 1.48 s to 0.35 s and 215 to 75 MB is the seed-text path against the packed file, both on this branch. Against main it is about 0.5 s to 0.35 s and 400 to 75 MB. The `map.var` map stage was 186 to 264 ms in earlier runs.

### door_state and thing_sounds, b7951ef6d3 (2026-12-23)

`thing_sounds` is red on main alone (c63e3ed043) with the same seven FAIL lines, so it is main's. `door_state` is green there only because the test's stub rooms were not found by server id (`main3/`). On the branch they are found, which showed the behaviour underneath: a room with no baked sides had every way MUME lists taken for a wall and opened. A checkout can meet that (between a map change and the next bake the edge table is refused and a new room has no row; `--map` of another map); a release ships a matching map and bake; no live map edit or room added in play exists. `DoorState.update_openings` now asks `KnownExits.sides_baked`. Test change, on Performance's word: the made-up maps are baked, room 1 has the ways MUME lists, and the old claim is checked with an id the table does not know, next to a map with no edge table and a room added after the bake. With the guard removed (not committed) those three go red (`fix1223/door_state.guard_out.log`); with it, 119 checks ok, `doors_smoke` 171 ok, scripts_compile 2089 ok.

### What refuses a map.var of another make (2026-12-23)

Another format number or seed: `src/shared/map/room_table.gd:434`, silently, the seed text is read. A missing or wrong-typed column: the check after it, with an error. A parser or door-rule change under the same seed in a checkout before the next bake: nothing; the bake reruns 8m on changed code, and `docs/current/map-seed.md` says to run it by hand. A hand-raised rules number was removed in b8e81706c9 (bake rule 4.3). Asked Performance: leave it, or an automatic hash of the rule sources in the head.

## Handoff / resume

Updated: 2026-12-23
Commit: perf/168-room-table-packed @ 3c41f5e466, pushed. Needs a bake: yes (3l, 6e, 6w, 8, 8f, 8g, 8m new, 8s, 8t). For the next baked package, not alone.
Result against main 89cca6448a, 30,057 rooms: map stage 497/525 ms to 378/348 ms, load peak about 400 MB to 75 MB, heap 376 to 53 MB.
Gate (rented machine, `--landing`): 202 of 205, 41 Python modules passed. Red, all on main 4b883223d7 alone with the same lines: `instance_cache_smoke` (node count 11365, was 9860), `redhorn_pass_smoke` (15161 props off the ground: boulder +0.99, boulder2 +0.24, boulder3 +1.12, boulder4 +2.32; 15257 way north not closed), `stairs_smoke` (21570 rope ladder up into the prop tree). Same `data/store.json` on both.
`handover_check.sh` lacks only the gate record: a red gate's record is not copied to arch and main has no stored result for these three (coordinator asked to record main).
Also red on the later main d28fc99fd2, same FAIL lines (`instance_cache_smoke` node count there 11364, was 9859).
Outside the gate, main's too: `buildings`, `local_spaces`, `overlay_keys`, `room_windows` (same ERROR lines on main 4b3e586670), `thing_sounds` (seven FAIL lines on c63e3ed043).
Fix of main's own code on the branch: the `_far_held` race in `local_spaces.gd`, `room_entrances_smoke` red 1 of 3 before, green 6 of 6 after.
Accepted by Performance: from the seed's text (a checkout between a map change and the next bake) the map stage is about 1.5 s and the peak about 215 MB.
Test change: `door_state_smoke` bakes its made-up maps; "no side opened" is checked with an id the table lacks, a map with no edge table and a room added after the bake.
Landing merge check (about 10 s, names each old-table read by file and line): `python3 -m unittest tests.test_room_table_readers`. At main 954ee45f97 the merge is textually clean and main's 6 new commits add no line reading the old tables.
Reviews: full at b7951ef6d3, short ones for each later change, the last LAND at 3c41f5e466.
Unverified: exported build not run; bake output not compared; WARN error lines in passing gate tests not compared with main.

## Taken up again, and what it gives in speed, 2026-12-22

The user: 'This was not only ram work, you said packed tables allow faster access'. True of the reads. For building rooms the gain is small: Evidence: 2,997 rooms built with every read timed, 2026-12-11 (<storage>/perf/tiles-1210/s6c/probe2-4.log, BuildClock): room table reads (catalogue.field, exits_of) 0.15 to 0.21 % of the build time, layout reads (beside, cell_of, frame_of) 2.6 to 2.8 %, the ground piece 70 to 71 %. Only the wrapped accessors are timed, direct reads of rooms[...] are not. So the speed shows where the whole table is walked (routes, scans at a change of place) and at the start's map stage, not in the frame rate.

## Independent review 2026-12-23 · b7951ef6d396 · sonnet-reviewer

- reviewer: sonnet-reviewer
- model: sonnet
- day: 2026-12-23
- sha: b7951ef6d396
- verdict: land
- check: room_table_smoke, room_table_parts_smoke, test_map_table.py, test_room_table_readers.py
- measured: map stage 497/525 to 378/348 ms and load peak 400 to 75 MB against main 89cca6448a (heap 376 to 53 MB)
- remaining: delete the unused RoomTable.holding(); rules version in map.var's head not built; next baked package writes map.var; topic tour lines are outside this slice
- source: <storage>/perf/world-store-1221/perf168/review-land.md
- recorded_by: worker-reviewer-PERF.168-09022bb7

## Independent review 2026-12-23 · 5b7fe2436320 · sonnet-reviewer

- reviewer: sonnet-reviewer
- model: sonnet
- day: 2026-12-23
- sha: 5b7fe2436320
- verdict: land
- check: room_table_smoke, room_table_parts_smoke, test_map_table.py, test_room_table_readers.py
- measured: map stage 497/525 to 378/348 ms and load peak 400 to 75 MB against main 89cca6448a
- remaining: the next baked package writes map.var; the topic tour lines are outside this slice
- source: <storage>/perf/world-store-1221/perf168/review-land.md
- recorded_by: worker-reviewer-PERF.168-06b90f55

## Independent review 2026-12-23 · dccc058010d7 · sonnet-reviewer

- reviewer: sonnet-reviewer
- model: sonnet
- day: 2026-12-23
- sha: dccc058010d7
- verdict: land
- check: room_table_smoke, room_table_parts_smoke, test_map_table.py, test_room_table_readers.py
- measured: map stage 497/525 to 378/348 ms and load peak 400 to 75 MB against main 89cca6448a
- remaining: Needs a bake (step 8m) and the landing gate; topic lines (six tips, Mobile East of Bree walk, hand check) are outside this slice; map.var carries no rules version (manual rerun of 8m after a parser or door-rule change, a bake reruns it); the _far_held fix has no deterministic test
- source: <storage>/perf/world-store-1221/perf168/review-land.md
- recorded_by: worker-reviewer-PERF.168-13ce6eb1

## Independent review 2026-12-23 · dccc058010d7 · sonnet-reviewer

- reviewer: sonnet-reviewer
- model: sonnet
- day: 2026-12-23
- sha: dccc058010d7
- verdict: land
- check: room_table_smoke, room_table_parts_smoke, test_map_table.py, test_room_table_readers.py
- measured: map stage 497/525 to 378/348 ms and load peak 400 to 75 MB against main 89cca6448a
- remaining: Needs a bake (step 8m) and the landing gate; topic lines (six tips, Mobile East of Bree walk, hand check) are outside this slice; map.var carries no rules version (manual rerun of 8m after a parser or door-rule change, a bake reruns it); the _far_held fix has no deterministic test
- source: <storage>/perf/world-store-1221/perf168/review-land.md
- recorded_by: worker-reviewer-PERF.168-13ce6eb1

## Independent review 2026-12-23 · 3c41f5e466cf · sonnet-reviewer

- reviewer: sonnet-reviewer
- model: sonnet
- day: 2026-12-23
- sha: 3c41f5e466cf
- verdict: land
- check: room_table_smoke, room_table_parts_smoke, test_map_table.py, test_room_table_readers.py
- measured: map stage 497/525 to 378/348 ms and load peak 400 to 75 MB against main 89cca6448a
- remaining: Needs a bake (step 8m) and the landing gate; topic lines (six tips, Mobile East of Bree walk, hand check) are outside this slice; map.var carries no rules version (manual rerun of 8m after a parser or door-rule change, a bake reruns it); the _far_held fix has no deterministic test
- source: <storage>/perf/world-store-1221/perf168/review-land.md
- recorded_by: worker-reviewer-PERF.168-3d6bddbe

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
