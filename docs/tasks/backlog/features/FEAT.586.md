---
id: "FEAT.586"
kind: "feature"
status: "open"
priority: "P0"
area: "feature"
renamed_from: []
owner: "Bake"
stage: "in-progress"
branch: "perf/bake-memory-setting-1222"
worktree: "mume3d-bakeslow"
stage_note: "The user, 2026-12-22, on whether the Bake session may take this over: \"Take over, decide what you do. I know some steps are not doable without godot due to shader use, but i think this is mostly one or two.\" Order of work: 1 close the holes (FIX.1402 unwatched layers, FIX.1401 one layer list, then compare a kept bake with a fresh one); 2 delete repeated work (PERF.177 second land pass, FEAT.599 one layout instead of seven, the edge table read once); 3 quieter alarms (PERF.173 rules file by part, PERF.174 far view, code lists per maker); 4 finished results beside the line; 5 lower floors (PERF.76, PERF.77). A Godot step goes to Python only where that saves time or removes a twin; the far view stays in Godot for its shader. Evidence: <storage>/bake-review-1221/STUDY.md."
assignment: {"session": "2745cdd2-aab8-5221-8987-7075e448bfa1", "name": "Bake", "machine": "archalpha", "worktree": "mume3d-bakeslow", "branch": "perf/bake-memory-setting-1222", "started": "2026-12-22T01:02:01Z"}
---

# FEAT.586 — The bake is Python: every Godot step ported, steps talk through the store, the last step writes the game's binaries
## Goal and scope

The user, 2026-12-09, on the bake of package huntbake:

> We said each step writes into the store. At the very end we produce binary for the game. This was agreed design

> What I said was - instead of json files in the end, write binary. Game reads only binary. THIS was desired, not twins.

> why is this not passed throug the store? THis is the idea. steps communicated data through the store

> Write this down as one topic ticket, to convert everything to python.

> Every step is SINGLE, every step is RESUMABLE (...) This is a MUST

One topic, three parts, in this order.

**1. Every Godot step of the bake becomes Python**, computing per room or per piece and putting its results into the piece
store (ADR 0256), as the edge step already does. The Godot steps of a release bake today, with the time of the 2026-12-09
bake (first run / the resume with unchanged inputs):

| Step | Script | What it does | Result today | Time |
|---|---|---|---|---|
| found pass 1 | `tools/found.gd refresh` | the found layer's placement answers before the bake | a file in git | left out in landings |
| rooms layout | `bake/steps/layout_rooms.gd` | the map laid out without land: each room's storey and rectangle for the room facts | the store, by a transformer | 410 s (306 s waiting for a slot) / 3 s |
| settle input and census | `tools/found.gd bake-input` | rooms on the land, rivers under bridges, decks, deathtraps, spaces, rects, paths | files | 57 s / 55 s |
| edges on the land | `bake/steps/edge_land.gd` | the land's answers for the edges that ask it | the store, by a transformer | 234 s / 211 s |
| ledge courses and way records | `bake/steps/bake_ways.gd` | ledge courses; stairs, ladders and slopes fitted on stage 1's land | files | 94 s / 93 s |
| ground ways seated | `bake/steps/bake_ways.gd --seat=ground` | the ways' ground ends on the final land | a file | 81 s / 82 s |
| found land | `tools/found.gd land` | placement answers on the final land and the layout the game draws | files | 87 s / 88 s |
| props layer | `tools/bake_props.gd` | props per room, before the bake when stale | a file | not run |

About 16 of 48 minutes in the first run and 9 of 27 in the resume; only the rooms layout replays. Order by time saved:
edges on the land; the ways (two steps, one port); found land with the layout (the same layout code as the rooms layout:
one port); the census; the found layer; the props.

**2. Steps talk through the store, never through files.** No step reads another step's file. The baked layout is the worst
case: one Godot run writes the whole map as `layout.json` (135 MB of type-tagged values for 30,035 rooms; over the store's
file limit, it stopped the push of package huntbake), and the twin writer, the ground owners, the layout pieces check and the
verify read that file. ADR 0266's words asked for "per room and per space pieces/binary files written by the bake".

**3. The last step writes the game's binaries from the store; the pack holds no JSON.** ADR 0262's words: "we want godot
binaries", "Just do the conversion to godots binary". What was built keeps every JSON output and adds a binary twin beside
it, so the world pack carries the data twice (`rooms.json.gz` 13 MB and `rooms.var` 17 MB) and every new output inherits the
pattern. Wanted: one export at the end of the bake writes the files the game reads, binary only; the bake's checks and tools
read the store; a person who wants JSON asks an export command for it.

Not in this ticket: the land stages' own time (BAKE.108, BAKE.164, BAKE.109), the cave shell (PERF.78), the landing tools'
resume (PERF.80).

Owned paths: `bake/steps/`, `bake/layout/`, `tools/found.gd` and its tool, `bake/release.sh`, `bake/godot_variant.py`,
`bake/manifest.py`, the transformers.

Fact and owner: each ported step keeps its facts' one owner (docs/contracts/facts.json); the Godot writer is deleted in the
same branch as its Python one lands (rip out, never two writers side by side).

## Acceptance

- A release bake starts Godot only for the far view: `8f`, because the game's own land shader draws it on the graphics card, and `8g`, because the game's own
  `GroundRaster` is to have no twin in Python (ADR 0350). The user, 2026-12-22: "I know some steps are not doable without godot due to shader use, but i think this is
  mostly one or two."
- No bake step opens a file another step wrote: every hand-over is a piece kind in the store with one owner
  (a contract test forbids the rest, ratchet 0).
- The world pack holds no JSON the game does not read, and no file with a twin; the game reads binary only.
- A bake with unchanged inputs runs no step's computation; a one-room edit re-runs what that room reaches, stated per step.
- Every step of the bake can be run alone and resumed alone, by name.
- The baked world is the same within the verify's tolerances before and after each port (compared on the files of a kept bake).

## Validation

Per slice: the Python tests of the ported step and an equality proof against the Godot step's output on the whole map, made on the files
of a kept bake; the reviewed branch rides in the next normal bake (ADR 0524). Timings warn, never fail.

## Decisions and evidence

- ADR 0256 (piece store), ADR 0262 (binary files for the game), ADR 0266 (baked layout): the decision texts of 0262 and 0266
  describe JSON files with twins; the user's words in them and above ask for pieces and binary. A new ADR for part 3 marks
  0262's decision text superseded where it differs.
- Step logs of the 2026-12-09 bake: `<storage>/bake-logs/20261209-182545-world` and `<storage>/bake-logs/20261209-192609-world`.
- Tonight's stopgap: `layout.json` is kept in the bake's folder only (`bake/manifest.py` OUTPUTS, kept "bake"); the branch
  `fix/layout-gz` (the file gzipped, a size check before the release is placed) is superseded by part 2 except for its size
  check, which is worth keeping.
- Godot cannot open the store (no SQLite without an addon, ADR 0220): until a step is ported, a Python wrapper puts its
  output into the store as pieces, as the rooms layout and the edges on the land already do.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing
Validation: none
Next action: the Bake reshaping session plans the slices (BAKE.123 is theirs) and starts with the edges on the land
Blockers / unverified: why the edges on the land took 211 s with unchanged inputs is not read yet

### Slice 1a: the baked layout through the store, no layout JSON (branch `feat/layout-pieces`, 2026-12-09)

Implemented:
- The found land producer hands its layout over as Godot binary (`LayoutEmit.write()`, `found.gd land|layout --emit=FILE`); the JSON
  writer (`BakedLayout.write()`, `found_tool.gd write_layout()`) is deleted.
- `bake/transform_layout.py step` (STEP_CODE row `layout`) runs the producer and puts the layout into the piece store, read-on-write:
  kinds `baked_layout` (a field of the layout), `baked_room`, `baked_space`, `baked_ground` (the form: `bake/baked_layout.py`).
  Measured on the shipped layout: 61,774 pieces; `grounds` is 113 of 137 MB.
- `bake/ground_owners.py`, `bake/tools/layout_pieces.py` and the verify's layout check read the pieces.
- `bake/transform_layout.py export` writes the game's `layout.var` from the pieces; the game reads only that (`BakeFolder.LAYOUT`,
  `WorldPack.read_file()`). The file is out of `godot_variant.TWINNED`, `manifest.OUTPUTS` and `packs.json`.
- Contract: `tests/test_baked_layout_pieces.py` (nothing in `bake/`, `tools/`, `src/` names the old file, ratchet 0).

Open:
- The step runs its Godot producer every time: its inputs (the bake folder's land, found.json, the overlay layers) are not pieces yet,
  so it has no honest skip. The pieces are read-on-write, so the steps after it see only what moved.
- `overlay.var` is still written by the producer straight into the bake folder (binary, but not through the store).
- `tools/edges_parity.py` keeps the rooms-layout producer's JSON emit in its own scratch folder (renamed; `bake/transform_layout_rooms.py`'s
  hand-over is JSON too).
- The ADR for part 3 (ADR 0262's decision text superseded where it differs) is not written.
- No bake was run: the first release bake with this branch is its proof (the pieces put together are byte for byte the layout.var of
  today, measured on the shipped file).

### Slice 1b, the bake's half: the layout as the game's row file (branch `feat/layout-pieces`, 2026-12-10)

Implemented:
- Merged `origin/perf/load-tables-by-row` @ c023945cb8 (WorldRows, rows_file); `bake/godot_variant.py` resolved by hand.
- `bake/godot_variant.py`: the native kinds the layout needs (Vector2/2i/3/3i/4, Rect2, Transform3D, Color, StringName, packed
  String/Vector2/Vector3/Color arrays, int keys, Vector keys), encoded and decoded; held to Godot's own bytes
  (`tests/fixtures/world_pack/native_fixture.bin`, written and checked by `tests/world_pack_twins_smoke.gd`).
- `bake/layout_rows.py`, the one owner of the layout's row form and of the ground records' defaults: table `grounds` (a row a room,
  sparse against the defaults), table `fields` (a row a field), table `objects` (a row a script object, referenced as `{"@": id}`),
  head `rooms`, `room_ids`, `world_cells` (three packed columns). No tagged value is in the file.
- `python3 -m bake.transform_layout rows --out=FILE` writes it from the store's pieces.

Not done: the game's reader. `bake/transform_layout.py export` still writes the interim layout.var and the game reads that; the row
file is not the game's file yet. Next: `BakedLayout.fill()` over WorldRows (each of the 10 classes its `from_row`/`to_row`, the tagged
decode deleted), `GroundHeight._record(id)` on the `grounds` table with the file's defaults, `export` and `pack` switched to
`layout_rows.file_of()` and the interim deleted, then the `load.layout` measurement. PERF.84 holds what stays eager.

### Slice 1c: the game reads the layout's row file (branch `feat/layout-pieces`, 2026-12-10)

Implemented:
- `BakedLayout.open(folder)` and `BakedLayout.fill(catalogue, rows)` over `WorldRows`: the fields from the `fields` table, the script objects
  from the `objects` table by id (one generic builder over `BakedLayout.CLASSES`, the reverse of the one generic writer), the world's cells
  from the head's columns. The tagged decode and the whole-file `read()` are deleted; `fields` and `objects` are dropped after the fill.
- Ground records: `MapLayout.ground_record(id)` is the one read (`GroundHeight._record()`, `BakedLayout.baked_room()`): the game reads the
  `grounds` table a room at a time, the bake's producer the records it has just made. A contract test forbids any other read.
- `bake/transform_layout.py export` and `pack` write `layout_rows.file_of()`; the interim old-format export and the `rows` command are
  deleted. The file is still named `layout.var`.
- The `grounds` table carries no defaults table: the accessors of `ground_height.gd` run in the bake's producer too, on records with no
  file, so they keep their defaults, and the Python copy of them is deleted (the file grows 20 KB).
- Merged `origin/perf/load-tables-by-row` @ f47107b5a0 (`bake/game_rows.py` owns the row tables, one `write_file`).

Not done: the Godot smokes beside `baked_layout_smoke`, `scripts_compile_smoke`, `architecture_smoke` and `found_land_smoke` (run before
the merge), the quick gate and the `load.layout` measurement: stopped for a landing package. A bake folder made before this branch
holds an old-format `layout.var`, which the game refuses with the remedy in its sentence: run the bake, or pull the world pack of a
release made with this branch. `python3 -m bake.transform_layout export` alone writes it only on a checkout whose store already holds
the layout's pieces (`python3 -m bake.transform_layout step` puts them); a checkout that only pulled a pack has none.

### Slice 1c, the review's fixes (2026-12-10; `<storage>/bake-model/switch/FABLE-REVIEW-LAYOUT-PIECES.md`)

- `MapLayout.take_grounds()` is the producer's one setter (it clears the file's rows); nothing else names `layout.grounds`.
- An old `layout.var` is refused with the real remedy (`WorldRows.open(path, writer)`, `BakedLayout.WRITER`).
- A fixture's pieces pass the store's canonical form before they are joined, as a release's do.
- The ground rows are read-only at every depth (`WorldRows.seal()`); the room view copies a step before it writes into it.
- Inside a release the verify's layout check must compare (`bake.tools.verify --layout-exported`); elsewhere it still says "not compared".
- The pieces' readers (`bake/ground_owners.py`, `bake/tools/layout_pieces.py`) open the store read-only and never create one.
- A float past float32 stays a double; a plain dictionary in the reference's form (`{"@": ...}`) stops the export; the native fixture
  holds PackedFloat32Array, PackedInt32Array, PackedByteArray and an int key (written by the Python encoder: `world_pack_twins_smoke`
  holds it to Godot's bytes at the next Godot run).
- Leftovers of the old file removed (export presets, count bands, the dead Dirty and INPUTS of the step, the no-op manifest stop).

Not run after these fixes: any Godot (compile included).

### Slice 2: the edges on the land, the land's answers in Python (branch `feat/edge-land-python`, 2026-12-10)

Decided (the coordinator, on the design note `<storage>/bake-model/switch/EDGE-LAND-PYTHON.md`): bank, sea and land answered from the
land in Python now; the rock face stays the one Godot question until the layout on the land is pieces (part c below).

Implemented:
- `bake/land_cells.py` `LandCells.sea()` / `.land()`: the one owner of the cell facts "is this cell sea" (the mean blue of its classes.bin
  texels, summed in float32, at or over `land_codecs.READ_SEA`) and "is this cell land" (`shape_checks.sample_drawn_many()` at its middle
  over 0.5), equal by construction to `LandAsk.land_sea_at` / `land_land_at` (facts.json row `land.cell`).
- `bake/edge_land/answers.py` `of_land()`: the bank (surface.json `borders.banks`: the room's own row, else a neighbour's back row),
  land and sea questions read from the land folder, every run (under a second on the whole map).
- `bake/transform_edge_land.py`: Godot (`bake/steps/edge_land.gd`, now face only) runs only when the face questions or the land moved
  (`faces_key()`, piece `land_asked/faces`); no face question, no Godot.

Slice 2b (same branch, lands with 2a):
- The cell facts as pieces: `bake/land_cells_step.py` puts kind `land_cells` (keyed `<stage>:tx,ty`, 32-cell world tiles) and exports
  `land_cells.bin` (bit 0 sea, bit 1 land; world.json `land_cells`) at the planes stage's end, beside the sea mask.
- The banks resolved once: `bake/side_banks.py` (rule bank(): own row of borders.banks, else the first room beside's back row; beside
  from the layout_room pieces) puts kind `side_bank` (keyed `<stage>:room`) and exports side_banks.json with its row file side_banks.var.
- The edge step's land, sea and bank answers read those files. The game reads them through LandCellFacts / WorldRows held by GroundLand
  (from the WorldSurface, or BakedFixture.SampledLand in smokes): LandRead.cell_sea, cell_land, side_bank.
- Redirected and their own cell computation deleted: LandAsk (land_bank, land_land_at, land_sea_at gone), map_terrain sea_look,
  water_reaches, path_rules, forest_band, GroundHeight.open_cell, ground_edges, terrain_facts; WorldSurface.banks and
  tools/edge_land_parity gone. facts rows land.cell and land.side_bank forbid the old reads (ratchet 0).
- Proof: on a copy of the shipped land, 0 of 536,976 land cells, 0 of 270,043 sea cells and 0 of 3,245 bank sides differ from the old
  GDScript readers; beside() on the no-land and land layouts equal for all 30,035 rooms.
"A release bake starts no Godot" waits for part c: the face question's inputs (elevation solve, ground records on the land) as pieces.

Slice 2b, pre-landing review fixes (Fable's review of 2a+2b, `<storage>/bake-model/switch/FABLE-REVIEW-EDGE-LAND.md`):
- A world without land_cells.bin or side_banks.var is refused once by WorldSurface.load_file (`error`, `loaded` false), like a missing fine
  grid; LandRead no longer logs per call; WorldSurface.cell_sea / cell_land and LandClasses.is_sea are gone (water_reaches reads LandRead).
- side_bank is a step of its own (`python3 -m bake.side_banks --map --land --stage`, release.sh 6s, preview_bake.sh --steps=edges): it reads
  the layout_room pieces through a Dirty that declares them (a changed layout wakes it) and puts pieces only; the planes stage exports the files.
  A layout_room piece of a room the map lacks is an error (NoRoom).
- The edge step reads the `land_cells` and `side_bank` pieces of `--stage` (release: land; preview: world, the shipped land's), declared as its
  inputs; a stage without them is refused (NoLand / NoBanks). Tiers with no tile pieces put under stage `bake` (tile_keep.stage_name()).
- side_banks.json joins the other twinned JSON files in packs.json `never` and the preset exclude filters (tests/test_export_filters.py holds all).
- tests/bake_folder_smoke.gd loads a small bake through WorldSurface.load_file and reads cells and a bank through LandRead; each missing file refuses.
- The sea mask's three cell reductions beside land.cell's `sea`: FIX.1059 (the cuts raster that does not fit now raises).
- The parity scripts (cells_parity.gd, beside_dump.gd) are not kept: they compared against the readers deleted here, which they would have to
  bring back as a second decider (forbidden by land.cell). Method and numbers stand above.
- beside: the no-land layout (layout_room) and the land layout are not equal by construction (beside reads lifts and ground bands, which the
  land decides); 30,035 rooms equal today is a measurement, the rule test (tests/test_land_cells.py BankStep) holds that the table's beside
  is the layout_room pieces' and a changed layout wakes the step.

### Slice (planned, from PERF.62 piece A, 2026-12-10): land outputs as tile pieces: height, classes, sea mask, faces, water, cover
Bake reshaping schedules it after the edge_land port. The far step (`bake/far_levels.py`, PERF.62) was cleared to read six
existing land outputs as files until their owners put them as tile-sized pieces (one owner each, keyed by their true inputs,
read on write). Each owner moved here deletes its rows from `bake/far_levels.py` `FILE_READS` and from the ratchet set
`CLEARED` in `tests/test_far_levels.py` (`test_the_far_step_reads_no_file_beyond_the_cleared_table`):
- `height.bin`, `classes.bin`: `tools/world_bake.py`.
- `sea_mask.bin` and `sea_mask.json`: `bake/sea.py`.
- `faces.bin`: `bake/face_kinds.py`.
- `water.bin`: `bake/planes_faces.py`; `water_sheet.bin`: `bake/water_verdict.py`.
- `cover.bin`: `bake/cover_stage.py`; `surface_mask.bin`: `bake/surface_io.py`.
- `world.json` (the box and those files' specs) leaves the table last, with the last of them.

## The user, 2026-12-22

Asked by Orga whether the Bake session should take this ticket over in the order of its study (close holes, remove repeated work, then convert the remaining Godot steps where that helps), the user answered: "Let bake session decide". The pause of 2026-12-15 no longer blocks it; the Bake session decides on taking it and on the order.

## Rules this rebuild must make true 2026-12-22

Breaches of the bake rules that end with this ticket (docs/contracts/bake-rules.md part 10, 2026-12-22). The branch that repairs one deletes its row there.

- 1.1: step 5 also decides houses and sides, 7p the last heights of the walks, 7c the ground field, 7s the rooms' own land. One job a step.
- 1.3, 1.5: 7p, 7c, 7k and 9 write six files of step 5 again: corridors.bin, world.json and .var, play_zones.json and .var, manifest.json. (hand_receipts.json is written by 8w alone since
  the 13:00 bake of 2026-12-22; 7s hands its part over as a piece.)
- 1.5: only a test or a tool started by hand reads 8o's file, corridors.bin, cover.json, side_ways.json.gz of 7s (tests and the walls census), masses.json and unstacked_ups.json;
  paint_classes.bin is opened only to compare its own sum. 8o goes whole; 8i keeps its four functions.
- 1.6: 8t builds the rooms in Godot although no shader draws there. It becomes Python.
- 2.4: seven switches are read past `env()`: MUME_CUTS (bake/layout_py/world_surface.py:720), SHAPE_LAND_ONLY (bake/planes/walked_surface.py:14, :30), MUME_PLANES_IN_PROCESS
  (bake/world_bake.py:745), RING_DEBUG (bake/side_pieces/city_ring.py:988, :999), SIDE_CLOSURE_LIST (bake/side_plan/closed_sides.py:539), BAKE_PIECE_CHECK
  (bake/shared/piece_runner.py:324), BAKE_PIECE_WORKERS (bake/shared/pool_size.py:73, :150). Then the test tests/test_bake_knobs.py follows a name through a constant.
- 2.5: world.json and its piece world_meta hold the hash of the map and the sum of found.json (bake/world_bake.py:667-669).
- 2.5, found by the rehearsal bake (FEAT.708): mountain_block of 5 holds two clocks (clearance_seconds, unpit_seconds); edge_land.inputs of 6e, baked_export of 8x, room_tiles.export of
  8te and side_chunk.export of 8ce hold positions in the store's journal, so a forced run writes another piece for equal files. Only 10 reads one of them (baked_export).
  land_snapshot and land_keep.* hold a command line, read lists and clocks; they end with BAKE.102.
- 2.6: ten steps from 7p to 8t read files of other steps; the numbers in tests/test_bake_rules_page.py only fall.
- 3.3: world_edges, surface_doc, world_meta and surface_inputs are whole documents in one piece (3 to 284 MB); world_edges changed in 25 of 47 bakes and woke 26 runs.
- 4.2: shaders and run.sh count by their bytes, so a comment wakes 8f, 8g and 8t (bake/shared/manifest.py `file_sha()`, `code_sha()` knows .py and .gd only).
- 4.2: `side_view:global` (bake/side_pieces/side_keys.py:325) is one sum over 14 tables, the box and the land's shape: 7s makes all sides again when one of them changes.
- 4.2: step 8 is woken by 63 files and opens 26 of them: PERF.196, which looks at every step.
- 4.3: five keys still hold a number raised by hand that decides nothing (HAND_KEPT in the page's test). One number decides something: `index_version` of the
  index of the rooms in a space and in a frame (bake/inputs/layout_members.py:14; transform_rooms.py:56, stored_layout.py:46 and input_view.py:50 pass no `rebuild`).
  The index of what a way read went with PERF.180; its rows stay in a kept store until BAKE.139 (kinds and indexes that nobody writes) sweeps them.
- 1.7: 8f installs no stop handler. A stop ends it at once: the drawing under way is lost and its temporary folder stays, up to 1.5 GB (found by the review of PERF.174).
- 4.6: the height data, the floor shifts, the bake calls and the surface state have caches with rules of their own.
- 4.7, speed: every step's own process parses the bake's source files again for their sums, 2.3 s in 5 and in 7, about 15 s over all steps (measured 2026-12-22 on the files of a kept bake).
  The runner has the sums in <work>/source-sums.json (`code_ran.source_cache()`); the step's process may read them, never write them.
- 5.1, 5.3, 5.4: bake/shared/story_cache.py imports the runner's bake_inputs; two modules import a tool; five modules edit the search path.

Rule changes this ticket has to follow: a step that can run longer than five minutes saves finished units on the way (1.7); every step that calculates by unit has the test that an edit equals a cold run (3.7, FEAT.708).

## Measured and not built: a key by function instead of by file, 2026-12-22

Would the steps wake less often if a kept result named the functions that ran, not the files they stand in? Measured on the 44 releases of the week of 15 December with the functions that ran in the bake of 21 December
(`<storage>/bake-review-1221/checks/byfunction/RESULT.md`): by file 360 step runs were woken by code, 957 minutes; by function with each module's own level whole 323 runs, 887 minutes; by function and by the names each function reads
239 runs, 689 minutes. That is at most 12 % of all step time, and steps 5 and 7 would still run in 23 and 22 of 28 cases. Decided by the Bake session: not built. Smaller shared files, a list of code for each part of the land step and
cheap cold runs bring more for less (rule 4.2: a file holds one subject).
