---
status: current
checked: 2026-12-21
---
# The bake pipeline

The bake lays a Middle-earth heightmap under MUME's rooms and writes the land, the water and the ground the client draws.
It runs offline in Python (`bake/world_bake.py` and its modules) on the map, Arda, the found layer and the hand layers, and
writes `data/world/`. This page covers its stages, inputs, outputs, recipes, determinism and timings. How the analysis that
feeds it is made is in [map-knowledge.md](map-knowledge.md); how the client reads the land is in ground-and-ways.md.

What a step and bake code may do stands in [the rules of the bake](../contracts/bake-rules.md); where this page says something else,
the rules hold.

Start with [the release bake, step by step](bake-steps.md): the runner, every release step (inputs, outputs, the hard
part, how it redoes an edit), why the bake is as complicated as it is and the simplification candidates. Where this page
and that one disagree, that one was checked against the code last (2026-12-13; it lists this page's stale places).

## File map

| Path | Role |
|---|---|
| `bake/world_bake.py` | Step 5: command line, `BakeContext` and `STAGES` (read, fit, heights, fine_field, write, planes); re-exports every name of `bake/` |
| `bake/land/heights_step.py`, `bake/land/heights_pieces.py`, `bake/land/heights_report.py` | Step 5h: the trial passes and the real one (read, fit, solve, land); the pieces it hands to step 5; its report's lines |
| `bake/shared/common.py` | Log, project paths, terrain sets, JSON, digests, the FLOW order |
| `bake/shared/mapxml.py` | `read_map()`, `default_map()`: the MMapper XML |
| `bake/shared/shapefile.py`, `bake/land/arda.py` | ME-GIS shapefiles; Arda as pictures, the blend of room heights into the heightmap, the coast carve |
| `bake/land/warp.py` | The thin-plate spline from MUME cells to Arda km (`fit_warp`, `WarpGrid`) |
| `bake/land/arda_cache.py` | The warp and Arda's pictures bent to the cells, made once per inputs' hashes and kept in the process (the story passes) and under `store_paths.cache("bake-arda")` |
| `bake/inputs/spaces.py` | The client's spaces, rectangles and trodden paths from found.json's `bake` section (`found_bake`, `client_spaces`) |
| `bake/land/room_heights.py` | The map-wide room-height solve (`room_heights()`), word cues, rivers, flat clusters, corridors |
| `bake/land/knowledge.py`, `bake/land/area_solve.py`, `bake/land/relief_land.py` | The knowledge layer per area: facts into the solve, an area solved again, the land of a relief area |
| `bake/land/solve_prepare.py`, `bake/land/window_solve.py`, `bake/land/held.py` | A height window's problem: all its solve takes, cut from the map (`prepare()`), solved from that alone (`solve()`), a room or a room's field left out stops it (`Held`, `Asked`) |
| `bake/land/solve_regions.py`, `bake/land/window_pieces.py` | The windows of a pass in forked workers and their merge; a window kept with one sum per field of its problem, the code and the files of its solve, and read back while all of them hold |
| `bake/land/readings.py` | The room readings' heights in the first solve (`reading_pass`) |
| `bake/land/story.py` | The story: ups and downs, storeys, hand statements, the squeeze (`story_begin`, `story_enforce`, `story_finish`) |
| `bake/land/hand.py` | Hand layers: rivers, summits, ledges, land extras, statements; `carve_rivers`, `rivers_rising` |
| `bake/land/settle.py` | `MapLayout.settle_surface()` ported: bridges' decks and banks, parity checks |
| `bake/land/fine.py`, `bake/land/fine_stage.py`, `bake/shared/fineio.py` | The fine grid (8 points a cell): floors, bands, sides stamped; `height.bin` derived from it; its file |
| `bake/surface/surface_io.py` | The surface's inputs (`surface_inputs`), its files (`write_surface`; `write_paint` is in `bake/surface/paint_files.py`), `surface_stage` |
| `bake/paint/paint_stage.py` | After the planes stage (release step 7p, its inputs from the piece store; without release steps `world_bake.paint_after_planes()`, a fresh process): `paint.bin` and `paint_ways.bin` made on the final plates (the surface's constraints made again from the inputs pickle, each plate the planes stage moved set to its place in `surface.json`) and `corridors.bin` written with the final floors and the final land under its lines; one held `WorldFolder`, flushed once (BAKE.3 step 2b) |
| `bake/water/water_model.py` | The water's numbers and rules: `CASCADE_LEAST`, `FALL_LEAST`, `FALL_CURTAIN`, `step_kind(drop)`, `is_fall(step)`, and the writer of `water.bin` / `water.json` (`write_runs`, `write_document`); `tests/test_water_model.py` holds the shipped steps to it |
| `bake/edges/door_sites.py` | The one door API: `doors_of()` lists the portals' doors on stamped rooms' sides, `door_point()` places one, `clearance()` keeps the mountains off it, `hold()` lays each threshold at its room's floor |
| `bake/shared/story_cache.py` | The story passes' floor shifts kept by the inputs they read, the compiled landform objects, the arguments, the knobs and the code they ran (BAKE.10 step 3) under `<storage>/cache/bake-story` |
| `bake/shared/code_ran.py` | The one code rule (PERF.91, ADR 0314): the files a step run in one process ran, recorded at run time (sys.monitoring, forked workers included, kernels by library, memos keeping the files their fill ran), closed by the import rule, summed per file, kept as `<step>.code` sets |
| `bake/mountain/field.py` | The mountains' relief; the fall beside a mountain room standing over the land (cliffs) is always made, no option; the mid grid is made by block with a halo (`MountainField.build()`, the same bytes as the whole window); with `--tile-pieces` each block is a piece of the bake store, read back where the hash of what its window reads is unchanged (FEAT.517 round 2; the one-key cache is gone). The ridges' centre is a constant, `RIDGE_MEAN` |
| `bake/tools/verify.py`, `tests/test_bake_rules.py` | the verify (`python3 -m bake.tools.verify DIR`); the rules on made-up land (unittests) |
| `bake/land/face_line.py` | The one natural face line (FIX.268): a meander over the world that every maker of a natural face in the planes stage stands its face on (face bands, side strips, up/down steps, massifs' plateaus, word cliffs, land features); built faces keep their straight line |
| `bake/straight_faces.py` | the verify's natural faces on a cell line (FIX.268): creases running a cell's side on its line, by what lies across (rooms, open land, water); between two rooms they fail |
| `bake/held_over_drops.py` | the verify's graph numbers held over the land solved apart (FIX.266, FIX.267): a built floor plate over a drop, a room of water drawn under its level by another water body's sheet |
| `bake/shared/grid.py`, `bake/shared/noise.py` | Texel and fine-point grids (`FINE`, `UNIT`, `east_cells`/`north_cells`, `Upsampler`, `shift`, `extreme_filter`, the rect predicates, the step limits from `bake.json`); the hashed lattice noise shared with `layout_land.gd` |
| `bake/shared/words.py` | The word vocabularies the stages share (`SHEER`, `MARSH`, `WET_NAMES`, the face materials, `NATURAL_WALL`); a stage that needs more words builds its list from the alternations (`pattern()`); `tests/test_world_bake.py` lints a new copy |
| `bake/tools/compare.py`, `bake/baseline.sh` | Two bakes compared; the frozen-input baseline harness |
| `bake/shared/snapshots.py` | The stage snapshots (`--snapshots`, `--from-stage`; in the code keys) of a dev trial bake; a release keeps none (below, "Stage snapshots") |
| `bake/release.sh`, `bake/place.py` | The release bake's recipe as one script: a dry run of the commands, `--run` runs them with each step's wall time into one scratch folder; the verified release folder is then placed into `data/world` (or `--out=DIR`) by `bake/place.py`, `manifest.json` and `verified.json` last (below, "The release folder") |
| `bake/needs.py` | NEEDS BAKE, the one answer: a bake folder's `manifest.json` against the tree (`python3 -m bake.needs [DIR]`), as the steps and why (code, inputs, knobs). `land.sh`, `land_package.sh`, `quick_gate.sh`, `publish_pending.sh`, `preview_bake.sh` and `compare.py` ask it |
| `bake/shared/touched.py`, `bake/planes/planes_keep.py` | The planes tiles' outcomes as pieces, replayed where nothing a tile reads changed: a changed room record wakes the tiles within the tiles' read reach (`planes_faces.READ_CELLS`, 10 cells) of its core; a clean tile is solved all the same where its earlier neighbours left another land in what it sees (`Land.seen()`; [the step page](bake-steps.md#the-tiles-of-the-planes-stage)) |
| `bake/tools/influence.py` | `python3 -m bake.tools.influence A B --room=ID`: how far an edit reaches between two bakes (FEAT.163 step 3): per raster and per room floor the largest difference by distance in rings, the reach at 1 cm / 1 mm, the farthest changed points; `tests/test_bake_influence.py` |
| `bake/shared/surface_resume.py` | the fine grid's stamping and the solved surface, each kept by its inputs' hash in the bake store (`surface_resume.StoreKeep`, kinds `land_keep.stamp` and `land_keep.surface`; the passes after the planes tiles keep theirs the same way, `bake/planes/stage_folder.py` `KEPT_PASSES`) and read back by the next run of step 5 (FEAT.107, PERF.79); a hit hands the surface the same `solved` as a miss (`fine_stamp()` returns what it adds, `STAMP_READS` is its key's whitelist, a set keyed by its members; a miss logs the parts that changed; BAKE.4) |
| `bake/shared/call_cache.py` | Results kept by what they read (`MUME_BAKE_CALL_CACHE=off`: none; under the cache folder, `MUME_CACHE`). `kept()`: one bake call (the coarse bodies, the side plan), by its code, arguments and every file it opened. `TaskStore` (2026-12-03): a step's pure tasks, by the step's code, the files its modules read when imported, and each task's arguments as bytes, plus the files the task opened; the cave shell (`bake/cave_shell/step.py`) keeps each storey's plan, tiles, rooms and hidden-way tasks so, and a release that changes no cave bakes none again (about 1,700 task seconds before; `cave_shell.bin` the same bytes, `tests/test_cave_shell_store.py`). |
| `bake/shared/native.py`, `bake/story_sweeps.c` | The bake's C kernels, built with the machine's `cc` into the one native cache (`tools/native_cache.py`: keyed with the compiler's version, a failed build said once with its stderr), the Python loop where there is none; the story report's `kernel` (`c`/`python`, `kernel_why`) says which ran: the story solve's sweeps (FEAT.107) |
| `tools/surface_bake.py` | The land between the rooms as one solved surface (`build()`, modes quick and release): `build_constraints()`, `solve_all()`, the stages in order; re-exports every name of its modules below |
| `bake/shared/ctx.py` | The surface's fork context `ctx._C` (set once, inherited by the forked workers), the tile size `CORE`/`OVERLAP`, `pt_of`/`cell_of`, the pool |
| `bake/shared/surface_recipe.py`, `bake/shared/surface_math.py` | The surface's numbers and words; its numpy helpers (blurs, inpaint, upsampler, distance fields) |
| `bake/surface/surface_plates.py`, `surface_corridors.py`, `surface_cuts.py`, `surface_features.py` | The constraints: rooms and plates, walked corridors, cuts and portal faces, features from the words |
| `bake/surface/surface_window.py`, `surface_solve.py`, `surface_tile.py` | One tile: its window rasterised, the SOR/CG solvers, `tile_job()` |
| `bake/surface/surface_blades.py`, `surface_rivers.py`, `surface_borders.py`, `surface_paint.py`, `surface_outputs.py` | The whole-grid passes (blades, crags; rivers, drainage; room borders), the paint, the outputs |
| `bake/water/water_bake.py` | Rivers as one shape each, lakes, beds, banks, the steps between reaches (`water_reaches`) |
| `bake/planes/planes_faces_stage.py`, `bake/planes/planes_faces.py` | The planes-and-faces stage: the land solved again tile by tile, files rewritten in place |
| `bake/planes/planes_region.py` | One tile of the stage (`planes_region.run`, called by the stage; only the planes step's code key holds it): `STEPS` over a `RegionContext` (window, words, planes, side kinds, stand areas, faces, ledges, side strips, targets, solve, water, style, measures, report) |
| `bake/planes/room_planes.py` | Every natural room's plane `(h, gx, gy)` solved map-wide before the tiles |
| `tools/side_facts.py`, `bake/planes/land_features.py`, `bake/planes/massifs.py`, `bake/planes/word_cliffs.py` | Side facts from words, catalogue land features, hand massifs and up/down steps, word cliffs: the stage's extra terms |
| `bake/land/sea.py`, `bake/planes/side_kinds.py`, `tools/readings_sides.py` | Stages of the planes stage on the bake's own land (BAKE.12, BAKE.16): the sea mask from this bake's classes, the side kinds (`side_kinds.json` in the out folder, the faces' families and the rock barrier masses read it) ; `readings_sides.json` is an input built from clean inputs alone (the readings, the hand layers, the found layer's skies; no land) before the bake, at release step 1 or by `tools/readings_sides.py` on a branch: every layout reads it |
| `bake/room_rules/settle_input.py` | the settle input steps 5h and 5 make in process from step `3l` and `3r` pieces (no step between) |
| `bake/room_tiles/` (`step.py`, `produce.gd`, `rooms.py`) | The room tiles step (8t, PERF.36): each drawn room's ground by the game's producer, stamped, packed into `room_tiles.bin` |
| `tools/bake_probe.gd` | Measures room building (not a bake step) |
| `data/world/bake.json` | The recipe: sources, box, named places, rivers, roads, coast, heights, facts, palette; input only, no bake writes it (BAKE.3) |
| `data/world/*.bin`, `heights.json`, `surface.json`, `water.json`, `world.json` ... | The outputs (below) |

## The heights and the land

Two programs lay the land, one after the other: `bake/land/heights_step.py` (release step 5h) solves the heights and makes the coarse land, and
`bake/world_bake.py` (step 5) lays the fine land on them. Between them stand pieces of the bake store (`bake/land/heights_pieces.py`), no file.
`bake/recipe.py` holds both command lines, the same `heights_command()` for the release and the baseline.

`heights_step.main()` runs three passes (`heights_pieces.PASSES`), each read, fit, solve and land (below). The two trial passes then stamp the
rooms' floors (`fine_stage()`, the floors alone); what the land did to them (`story.floor_shifts()`) is what the next pass allows for. The last
trial's shifts are kept by `bake/shared/story_cache.py` under `<storage>/cache/bake-story` (`MUME_BAKE_CALL_CACHE=off`: none), keyed on the inputs, the knobs, and the code
files the passes really ran (recorded with `sys.monitoring`, plus the modules whose values those read and the code of the caches a pass
may hit; not manifest.py, needs.py). A hit skips the trial passes (`the trial passes: their shifts read back from the story cache`); a
miss logs the parts that changed. Both programs' logs say each stage's seconds; the committed `world.json` holds no run's clock.

## The stages

`world_bake.main()` builds a `BakeContext` and runs `STAGES` in order. A stage reads the context fields set before it and sets its own;
it returns `None` to continue or an exit code to stop. Stages 1 to 4 are step 5h's, 1, 2 and 5 to 8 step 5's.

1. **read** (`read_stage`): `bake.json`, the Arda paths (`--arda`, else `sources.default_root` relative to `data/world`),
   the map's rooms, and the client's spaces, positions and rectangles from found.json's `bake` section.
   Rooms moved or sized by the layout are applied (`apply_positions`, `apply_rects`).
2. **fit** (`fit_stage`): the warp from MUME cells to Arda through the named places, river and road rooms and the coast
   (`fit_warp`). `fit.folds` must be 0; the scale (km per room) is recorded. With the warp, `arda_cache.prepared()` makes Arda's
   heightmap (small, for the rooms' prior), the heightmap bent to the land's texels and the ground and classes bent to theirs, which
   the solve and land stages take. It keys them by the sha256 of the code, the Arda files, the recipe and the
   rooms' cells, names, terrain and areas; the later passes, step 5 and later bakes read them back (about 8 s a pass).
   `MUME_BAKE_ARDA_CACHE=off` makes them every time; `MUME_CACHE` moves the cache (default `<storage>/cache`).
3. **solve** (`solve_stage`): the map's main body (rooms joined by exits shorter than `heights.displaced_cut`), the spaces'
   rooms left out, the knowledge layer per area (`load_layer`), the readings' heights (`load_reading_facts`), the
   map-wide solve (`room_heights`), then the story (`story_enforce`). Defines `laid()` and `blended()`, which lay room
   heights and space footprints on the heightmap prior. A cell a room of a local space left (an instance's room off its MMapper cell,
   no room of the land nor footprint there, a room of the land beside it: `bake/inputs/spaces.py vacated_cells()`, FIX.442) is laid as plain
   land at its neighbours' level; `heights.json` `vacated` names these cells, the planes stage holds them (no neighbour's side fact
   digs into them) and the side pass lays a course facing one on its land, never `emptied`.
4. **land** (`land_stage`): the coarse land (2 texels a cell): surface areas solved again (`area_land`), the ground and
   classes images, rivers carved, the hand's rivers and summits, the coast carve, hand seats, rivers let down where they
   rise.
5. **heights** (`heights_stage`): what step 5h handed on, laid on this run's rooms and spaces (`heights_pieces.take()`). A part asked for that is not
   handed on stops the step with its name.
6. **fine_field** (`fine_field_stage` over `fine_stage()`): the rooms of storey 0 stamped on the fine grid, settled by
   the settle input, the hand's floors, then the surface (`surface_stage` → `surface_bake.build()`, unless `--surface off`).
7. **write** (`write_stage`): `height_fine.bin`, `height.bin` derived from it, the surface files, `heights.json`,
   `classes.bin`, `unstacked_ups.json`, `world.json`. The outputs' sha256 are `manifest.json`'s (written at the bake's end; the verify
   holds every file to it); `bake.json` is never written (BAKE.3 step 3).
8. **planes** (`planes_stage`): with `--planes-faces misty|all`, the planes-and-faces stage on the written world, in a fresh Python
   process (`planes_faces_stage.in_a_process()`: inside the bake's own process it ran about half as fast again; `MUME_PLANES_IN_PROCESS=1`).

### The surface

In `tools/surface_bake.py`, `build()` throws away the stamped flat squares and solves one surface through constraints (`build_constraints()`):
plates (a blob at each room's floor, radii per bearing, tilt), walked corridors between rooms that share an exit, cuts
(cliffs that wander off the cell lines), bridge strips, gorges and deathtrap features from words, hand rivers and
summits, open-water sides. Then `solve_all()`, borders (`border_relief`), `finish_rivers`, `drain_flows` (no FLOW exit
rises downstream), the water (`water_bake.water_reaches`), crags, blades, rock channels, ownership and
paint layers.

- **quick**: constraints stamped as fixed values, then a few red-black SOR sweeps that do not cross a cut.
  `--surface-cache DIR` reuses tiles whose constraints did not change.
- **release** (default): per tile with overlaps, the spline in tension solved by conjugate gradients from the quick
  solution, constraints put back, drainage.
- Rerun alone: `python3 tools/surface_bake.py --inputs DUMP.pkl [--mode quick|release] [--cells x0,x1,y0,y1] [--save DIR]`
  from the pickle `world_bake.py --surface-dump` wrote.

### The water

`bake/water/water_bake.py` runs inside `build()` on the final fine grid. A river's rooms are joined by one smooth line; the water is everything
within a half width of it, banks wandered by noise. Its level falls along the line in reaches (flat at the rooms'
floors, rapids between, a fall where the drop is too big). Lake rooms side by side are one flat body at their lowest
floor. Docks get a deck over the water. The bed is let down under the water and the banks raised outside it. Steps
between reaches are `foam`, `cascade` or `fall`. Output: `water.bin` and `water.json`.

### The planes-and-faces stage

`bake/planes/planes_faces_stage.py` `run(world, inputs_path, map_path, block, readings)` rewrites the world in place after the bake:
1. holds the hand statements' rooms and those of heights.json's `statements` and `hand_floors` (`pf.HOLD`);
2. reads side facts (`side_facts.facts_for_map`) and land features (`land_features.build`);
3. solves every room's plane at once (`room_planes.solve`, with `story_orders()` from the bake's `--readings`); the orders between two rooms
   that no planes meet are named in `planes_faces.json` (`planes.worst_unmet`), the worst first;
   a river's bank lifts a land room at most 4.0 under the water, except a miniature's land that a walked way in places: the river steps under it (FIX.1559);
4. prepares massifs, up/down steps (`massifs.prepare_steps`) and word cliffs;
5. solves tiles of 16 cells in nine colours, each held at the land round it (`planes_region.run`: the steps of
   `bake/planes/planes_region.py`; each tile laid by its own process into grids in shared memory, `bake/planes/tile_laying.py`; the documents folded and the files written once after the last, `bake/planes/tile_documents.py`); a failing tile keeps its land and is listed in the report.
   With `BAKE_JOBS` over 1 (machine.conf, default all cores) the tiles run in forked processes, each as soon as the tiles before it
   within reach are laid (`tiles_side_by_side`), and each tile's window constraints are built ahead
   (`WindowsAhead`): the same bytes for any count; the order makes the tiles nearly a chain;
   on the piece store a tile is solved again only where an input it reads moved: `bake/planes/planes_keep.py` TILE_READS names, for every
   surface input, PlanesContext field and world document, how a tile reads it (per room, records naming rooms, cells, a windowed grid,
   whole) or that it does not (`not_read`, with its reader: `levels` reaches a tile as `plane`); a tile reads its inputs through
   `TileInputs`, which raises on a `not_read` name or a name the table lacks, and the land through `SeenLand`, which raises outside the points its key covers;
6. joins neighbouring tiles' reaches (`planes_join.join_tiles`), lays steps, massifs and word cliffs, rewrites `sea_mask.bin`.
   Before step 1's side facts the stage makes the sea mask of this bake's classes and the side-kinds table on this bake's land (`side_kinds.stage()`), written to the folder as `side_kinds.json`: nothing a bake wrote earlier is read.
   The passes whose objects change the land one after another (the word cliffs, the cave mouths) run on the pool
   through `piece_runner.in_order()` (PERF.77). Each object names the boxes it reads and writes. An object starts once every earlier
   object whose box meets its own is committed, and commits go in today's order in the stage's process, so the bytes are the serial
   pass's. With `BAKE_PIECE_CHECK=1` a worker sees poison outside its boxes, so a read past a box shows in a test. The edge table is
   parsed once per stage (`WorldFolder.parsed()`). The passes after the tiles share one held folder, `bake/planes/stage_folder.py`: a document's text
   is parsed once until it is written again and every reader gets a copy of its own, and the massifs and the word cliffs hand the land on as the grid, so
   the join is the only one of them that packs it. The walked ways are all tested at once in the stage's process, and only those steeper than their
   rule (the walk rule, a hand's walk, the gentlest grade of a house's door) are graded, in key order (`side_land.grade_all()`): no way is a piece of the store.
7. seats the rooms off storey 0 again on the final floors (`story.reseat_storeys()`, over heights.json's `storey_seats`): the story
   seated them on its own floors, and the passes above have moved the land's rooms since. The tiles were keyed before this from
   the rows the write stage lays afresh each bake, so the second seating wakes no tile (`tests/test_storey_seats.py`).
Every natural face the stage makes stands on one wandering line, `bake/land/face_line.py` (the user: nothing natural on a cell line):
a face band's top off the bisector of the two stand areas (within the gap the band leaves, `bounded()`), a side strip's, a word
cliff's and a land feature's foot, an up/down step's cut, the massifs' plateau parting (each rect read at the warped point). One
field over the world, so the two rooms of a side, two tiles and the two sides at a corner read the same line; a word cliff whose
whole bays would stand a blade takes them shallower (`SHARES`). The river's closing joins no dry strip between waters a face's drop
apart (a pool over the river keeps its bank, 7658), and a water room's middle disc is labelled its own water (in
laid ground the patch says which points are whose water, bake/planes/laid_ground.py; a test keeps each river room's middle wet).
Environment switches (default on): `PF_SIDE_FACTS`, `PF_LAND_FEATURES`, `PF_MASSIFS`, `PF_STEPS`,
`PF_WORD_CLIFFS` (`=off` leaves the term out). It writes `planes_faces.json` (tiles, seconds, joins, massifs, `timing`: the
stage's parts in seconds, also its log's last lines).

## Bake map

Where a land fault comes from: each snapshot point of a bake (`--snapshots`, below), the code that runs up to it, what it makes and
which check reads it.

| Snapshot | Code | What it makes | Checks that cover it |
|---|---|---|---|
| `read` | `bake/land/read_stage.py`, `bake/shared/mapxml.py`, `bake/inputs/spaces.py` | rooms, spaces, positions, rects, trodden paths | `found_bake()` refuses a stale `bake` section; `tests.test_world_bake_found` |
| `fit` | `bake/land/fit_stage.py`, `bake/land/warp.py`, `bake/land/arda_cache.py`, `bake/land/arda.py` | the warp, Arda bent to the cells (height field: Arda's level) | the warp's folds (stops the bake); `world.json` `fit` |
| `heights` | step 5h: `bake/land/heights_step.py`, `bake/land/solve_stage.py`, `solve_prepare.py`, `window_solve.py`, `bake/land/room_heights.py`, `knowledge.py`, `area_solve.py`, `readings.py`, `story.py` | every room's height, the story | `tests.test_room_heights`; statements |
| `heights` | step 5h: `bake/land/land_stage.py`, `bake/land/relief_land.py`, `bake/land/hand.py` (rivers, summits), the coast carve | the coarse land, `ground`, `classes` | `relist_rising()` (FLOW exits, logged); `tests.test_world_bake` |
| `fine_field.stamped` | `bake/land/fine_stage.py`, `bake/land/fine.py`, `bake/land/settle.py`, `bake/mountain/field.py` | the rooms stamped on the fine grid, the mountains' field | floors, plates |
| `fine_field` | `tools/surface_bake.py` and `bake/surface_*.py`, `bake/water/water_bake.py` | the solved surface, the water, the paint | plates, floors, banks, pits; `tests.test_water_bake`; contract 8 (quick bake) |
| `write` | `write_stage`, `bake/edges/door_sites.py` `hold()`, `bake/shared/fineio.py` | the world's files | the verify (sha256, derivation, doors, parity) |
| `planes.tiles` | `bake/planes/planes_faces_stage.py` steps 1-5, `bake/planes/planes_region.py`, `room_planes.py`, `side_facts.py`, `land_features.py` | the land solved again tile by tile | pits, plates, floors; side facts measured (`planes_faces.json`) |
| `planes.massifs` | `bake/planes/massifs.py` (massifs, up/down steps) | massifs, steps | `tests.test_massifs`, `tests.test_updown_steps` |
| `planes.word_cliffs` | `bake/planes/word_cliffs.py` | word cliffs | `tests.test_word_cliffs` |
| `planes.beds` | `planes_join.join_tiles()`: steps between tiles' reaches, `water_verdict.sheet_beds()` | the beds under the client's sheet | banks; `tests.test_water_spikes` |
| `planes.pits` | `bake/land/pits.py` `fill()` in the join | hollows filled to their spill | pits (the verify) |
| `planes` | the join's `doors.hold()`, the banks, the side land, `pits.fill()` again after them (a rim those passes closed leaves no pit: FIX.442; held there the doors' thresholds where whole, `doors.whole_mask()`), `contract()`, the sea mask | the shipped world | all of the verify; the map tier (`quick_gate.sh --auto`: `height_invariants`, `ways_ends`, `placement_contract`, ...) |

## Stage snapshots

`bake/shared/snapshots.py` (FEAT.94, agent-efficiency plan C). A dev trial bake with `--snapshots [--snapshot-label=TASK]` keeps, in
`<storage>/bake-runs/<when>-<label>/` (`MUME_BAKE_RUNS` moves it), after each stage: `summary.json` (stage, seconds, the fields it set, the height field's range),
`height.npz` and `ctx.pkl` (the `BakeContext`, a plain pickle: a local function in it is refused); the `fine_field` snapshot keeps the
surface's inputs, the `write` one the written folder (`world/`). A release keeps no snapshot: the land is laid once (step 5), no step resumes from it (BAKE.102). The points inside a stage (`fine_field.stamped`, `planes.*`) keep
the height field only (`snapshots.probe()`). Nothing goes into the repo.

A join case: `MUME_BAKE_JOIN_CASE=<new folder>` on a bake makes the planes stage copy its held world folder there right before the join and write `join_args.pkl` beside it (`planes_faces_stage.write_join_case()`; the join's arguments, `join_args()`); a run knob, no key moves, the bake goes on unchanged. The case is the input of a join run outside a bake.

| Command | What |
|---|---|
| `world_bake.py FLAGS --snapshots --out DIR` | A bake that keeps its snapshots (the same bytes as without) |
| `world_bake.py FLAGS --from-stage=NAME --out DIR [--snapshot-run=RUN]` | NAME and the stages after it, from the snapshot of the stage before (the newest run that has one). Give the same FLAGS: a difference is logged, not refused |

## Inputs

| Input | Where from | Read by |
|---|---|---|
| The map | `--map`, default `default_map()`: `map.conf`, which is `store_paths.map_path()` (`MUME_MAP`, else the tracked seed in `data/map/`) | `read_map()` |
| Arda: `arda-dem/` and `me-gis/` | Use `python3 tools/store_paths.py arda`. The store's `arda/` takes precedence over the pulled copy. `--arda DIR` overrides | `arda_dem()`, `read_shp()` |
| The client's spaces, positions, rects, paths | `data/overlays/found.json` section `bake` (`found bake-input`) | `client_spaces()`, `bake_paths()` |
| Settle finds | the settle input made by `bake/room_rules/settle_input.py` from step `3l` and `3r` pieces | `fine_stage()`, story |
| Reading facts | the `fact` pieces of step 2 (`bake/facts/transform_facts.py`, ADR 0256) | `load_reading_facts()`, `room_planes.story_orders()` |
| Knowledge layer | `data/world/{pandora_areas,terrain_facts_hand,relief}.json`, release steps 1m (`area_mask` pieces), 1t (`terrain_fact` and `terrain_fact_area` pieces from 1m masks and 3l `layout_elevation`, no Godot) and 1r (`relief` pieces); `bake.json` `facts.areas` | `load_layer()`. The areas' room masks come from MMapper's graph alone (bake/inputs/area_masks.py, FEAT.607; where the hand's `terrain_facts_hand` lines attach), no height and no Pandora map; `relief.json`, the relief READING, is the Misty block's height prior (`prior: relief`) |
| Hand statements | `data/overlays/heights_hand.json` | `story_begin()`, `pf.HOLD` |
| Hand land | `data/overlays/{rivers_hand,land_hand,sea_sides_hand,massifs}.json`, `data/overlays/readings.json` (side facts' hand cliffs) | `bake/land/hand.py`, `massifs.py`, `side_facts.py`, `bake/planes/laid_ground.py` |
| Feature catalogue | `data/world/features.json.gz` | `land_features.py` |
| Hand sides | every `data/overlays/*.json`'s rooms' `boundaries` but `readings_sides.json`'s (summed by those alone) | the side kinds (`readings_sides.hand_sides()`) |
| Vocabulary | `data/vocab/step_words.json`, `data/vocab/terrain_kinds.json` | `bake/shared/vocab.py`, at import |

`found_bake()` refuses a `bake` section made for another map, or stamped for other layers than found.json's header.
Run the found refresh first ([map-knowledge.md](map-knowledge.md), "The found layer").

## Outputs and their readers

`world.json` names each file with its size and format; the client opens the files it names.

| File | Content | Runtime reader |
|---|---|---|
| `world.json` | What was made from what: map sha256, found header, box, files, `fit`, `heights` (layer report), `surface` | `WorldSurface`, `LandPaint`, `FoundLayer` |
| `height_fine.bin` | Fine grid, 8 points a cell (2 units apart), compressed (codec in `world.json`) | `WorldSurface.load_fine()`, `GroundHeight` |
| `height.bin` | Coarse heights, 2 texels a cell, float16 LE, deflated: the mean of the fine points | `WorldSurface` |
| `ground.bin`, `classes.bin` | Ground colour RGB8; land classes RGBA8 (forest, marsh, water 255/rivers 200, roads) | `WorldSurface`, `LandPaint` |
| `heights.json` | Per room `floor`, `core`, `inset`, `sides`; `fixed`, `water`, `hand_floors`, `statements`, `storeys_dropped`, `storey_seats` (the rooms each stacked room stands on, and the ways off storey 0), `squeezed`, `occupied`, `unmet`, `parity`, `dry_ground` (the rooms of water a reading or the hand states dry: the terrain they are laid as, `land` or a river's `bed`) | `HeightStory`, `WorldSurface`, `RoomDossier`, `MapExplorer` (`src/runtime/app/map_explorer.gd`) |
| `surface.json`, `surface_mask.bin`, `cuts.bin` | Plates, borders, terraces, steep walks; the cells the surface owns; cut bits between fine points | `WorldSurface` (plates → `RoomGround`; `owns()`) |
| `faces.bin` | The faces' families, RG8 two texels a cell: soft share and family + variant (rock, clay, sandstone, ice, cut bank, chalk; `bake/planes/face_kinds.py`, the planes stage's last pass, which also writes each room's face sides as heights.json `faces`) | `WorldSurface.faces_texture`, the land shader (`face_kind_at()`, four texels a vertex); `FaceDressing` and `SeaCliffs` read heights.json `faces` |
| `water_sheet.bin` | The water's sheet, decided once in the bake (`bake/water/water_verdict.py`, last in `join_tiles()`): deflated int32 runs `[row, first column, length, reach]` over every water point (reach > 0) and every dry point beside the water (reach < 0), then a float16 sheet height per point in run order; water.json steps carry `fall`, `falls` lists the curtains | `WorldSurface.sheet_height_at()` / `water_sheet_at()`, `WaterReaches`; the layout is `land_codecs.water_sheet_spec()` |
| (codecs) | What the bytes of `classes.bin` (water levels and the readers' cuts), `cuts.bin` (cut bits and crossings) and `faces.bin` (family steps) mean: `bake/shared/land_codecs.py` only; `tools/gen_land_codecs.py` writes `src/shared/map/land_codecs.gd` and `src/shared/world/shaders/land_codecs.gdshaderinc` from it (`tests/test_land_codecs.py` regenerates and compares) | every writer; `LandCodecs`, `LandClasses`, `BakedFile` (one decoder, a file that does not decode gives a reason: `WorldSurface.notes`, `LandPaint.notes`), the land shader |
| `water.json`, `water.bin` | Reaches, steps, rooms → reach, decks, vessels; water runs per row | `WorldSurface.load_water()` |
| `paint.bin`, `paint_classes.bin`, `paint_ways.bin` | Plate mask, routes, wear, wetness; route offsets. `paint_classes.bin` is the surface's (the planes stage reads and changes it); `paint.bin` and `paint_ways.bin` are made after the planes stage on its plates (`bake/paint/paint_stage.py`: no plate goes back to the bake's middle for a paint made before) | `LandPaint` |
| `massifs.json` | The massifs laid by the stage | `WorldSurface` |
| `sea_mask.bin`, `sea_mask.json` | Sea apart from lakes, made from `classes.bin` (its `classes_sha256`) | `WorldSurface.load_sea_mask()` |
| `side_kinds.json` | One kind per closed outdoor side on this bake's land (`bake/planes/side_kinds.py`), kept in the bake's folder only (neither the store nor git; its sha is in `manifest.json`) | The planes stage's face kinds and rock masses |
| `rock.bin`, `corridors.bin`, `steps.json`, `unstacked_ups.json`, `planes_faces.json` | Steepness per texel, walked corridors (the surface's rows for the planes stage's word cliffs; written again by `bake/paint/paint_stage.py` with the final floors and land), up/down steps, unpaired ups, the stage report | Tools and checks only |
| `ground_field.bin` | The ground field (PERF.62): what the ground is at every point a unit apart, from `cover.bin`, in tiles of 16 x 16 cells (`bake/surface/cover_field.py`) | `GroundFieldFile`: the painter, the cover, the side falloff |
| `land_inputs.bin` | The land's pictures made once in the bake (`bake/land_inputs/land_inputs.py`): country, the regions' rock, owned cells, plate cuts and the palette (kept as pieces in the store) | `LandInputsFile`, on the loader's thread; nothing in the game computes them again |
| `room_rows.bin` | The rooms' rows the land and the far step read (`b` for a room behind a secret way, the feet's `hidden`), beside `layout.var` | `RoomRowsFile` |
| `far_levels.0.bin` .. `far_levels.3.bin` | The land past the near levels (2, 8 and 32 units a texel; colour, bump and water, cover) drawn once by the far step (`bake/far/far_levels.py`, harness `bake/steps/far_tiles.gd`) with the land painter, as BC3 tiles with a 4-texel apron and their mips to mip 2 (about 211 MB), four parts each under 95 MB (ADR 0312) | `FarLevelsFile`, `FarLevelsWindow` |
| `land_place.N.bin` | The near land as place pictures, a block a tile of 256 units with a 4-texel apron, and the patches of the secret walks and the miniatures (`bake/far/land_place.py`, the format `bake/far/land_place_file.py`), four parts, each under 95 MB, whole tiles to a part (PERF.216) | `LandPlaceFile`, `LandPlace` |
| `reading_targets.json` | Rooms worth a sides reading (`tools/reading_targets.py`, not the bake) | Tools only |

The bake's outputs above (but `world.json`, `massifs.json` and `steps.json`) are the store's world pack (`WORLD_FILES` in
`tools/store_check.py`) and are gitignored. `world.json`, `bake.json` and the hand and knowledge files stay in git.

## Contracts

1. MMapper's coordinates are never changed; Arda is bent to MUME. A warp that folds stops the bake (`fit_stage`).
2. A draft area is never baked (`load_layer()`).
3. The bake reads the spaces only from a fresh found layer (`found_bake()`).
4. `height.bin` is derived from `height_fine.bin` (`derived_coarse()`), so the two never disagree; the verify checks the
   grid's sha256 and round trip, the derivation and that floors are flat (`verify_fine()`).
5. The planes stage keeps the hand statements' rooms and the lakes' rooms at the story's floors (`planes_faces_stage.run`, `pf.HOLD`).
6. No FLOW exit should rise downstream: the surface drains them (`drain_flows()`), and the FLOW exits that still rise by
   more than `RIVER_TOLERANCE` after the stage are measured and logged (`relist_rising()`), not refused.
7. `data/overlays/readings_sides.json` is built from clean inputs before the bake (release step 1 after the found pass, or by hand on a
   branch) and read by every layout; `tests/test_readings_sides.py` `OnTheShippedInputs` holds it fresh.
8. The sea mask matches the classes it was made from; a stale mask is not used (`WorldSurface.sea_mask_current`).
9. Every portal door's threshold lies at its room's floor (`doors.hold()`), applied as the last land write (the write stage and the
    planes stage's join); `world.json` `doors` lists the doors and the verify checks them (`doors.faults()`).
10. Every file of the world is written by exactly one release step, and only that step holds it in its folder: the land's by step 5
    (`recipe.LAND_FILES`), the few others by the step `recipe.TAIL_FILES` names (`recipe.world_file()` answers which);
    `tests/test_step_folders.py` `Declared.test_every_file_has_one_writing_step` holds it over the whole table (BAKE.102, ADR 0523).

## Code folders

ADR 0314: the bake's code lives in folders, one per step or library, declared in `bake/folders.json`:
- **Libraries** are ordered, and each may import the libraries before it. They hold machinery (the store, keys, codecs, readers
  of inputs), never a step's rule.
- **Steps** are imported only by the orchestrators (`above`: bake/world_bake.py, bake/planes/planes_faces_stage.py, the commands and
  bake/tools), and by other steps file by file. A rule several steps use is one file in the folder of the step that owns the fact.
  Each step that uses it declares that file, with its reason, in its `imports`. A step that needs another step's result, not its
  rule, reads that step's pieces.

`tests/test_bake_folders.py` checks every import, function-level ones included. It also checks that every module under bake/ is in
exactly one folder. An import across folders needs an entry with its reason in `tests/bake_folders_allowlist.json`. The list only
shrinks: an entry that no longer crosses fails the test until it is removed. Dynamic imports count as crossings, and star imports
fail. PERF.91 moves the modules into their folders slice by slice; until a slice runs, a folder is the module list in the
declaration.

**Code sets** (ADR 0324): a step's kept code set (bake/shared/code_ran.py, `<step>.code` in the store) holds the code that decides the step's
output and nothing else. That is the functions that ran for it, and its callers on the stack when its record began. It also holds the
modules whose values those functions read (the import rule). Code run under an import or under the **runner** does not count.
`runner` in bake/folders.json lists the code that runs, records or stores a step (the store, the record, the declaration, input lists, paths).
A set does not depend on what the process ran before. `python3 -m bake.tools.code_sets --check` holds each set within its row's declared code
(`manifest.declared_files()`: the row's entries, its `callers`, the entry of a step it hands on to, the kernels). The check also fails a set
that holds a folder it must never hold (a cave-shell file in land, water, planes, paint, surface or the windows).

**Way records as pieces** (the ways port, 2026-12-11; the user: "The pythin scripts must be writing directly into store"): no Python step
rewrites ways.json.gz. The ends of step 6w (`way_end`) and the ways through a side of step 6e (`side_way`) are the base; each later writer puts its own kind, keyed by room or side row,
read-on-write: the ring gates `way_gate` (planes stage), the face walls `way_wall` (side stage), the cave shell's `way_shell_seat`,
`way_shell_window` and `way_shell_crossing`, the seat on the final land `way_ground_seat` and `way_height` (step 8s).
`bake/ways/way_records.py` `taken()` lays them over the base in that order; `bake/ways/way_export.py` writes the game's file and its twin
(step 8w). A non-release world bake keeps its pieces in a scratch store
and exports at its end. Rule tests: `tests/test_way_pieces.py`.

## Recipes

The Godot steps go through `./run.sh --headless`, which takes a slot.

### The release bake

The release bake makes the world in a scratch folder and places it into `data/world`. `bake/release.sh` holds the steps: `release.sh --dry-run` (the default without `--run`)
prints each one's command, and with `--run` it runs them in order at the machine's NICE, prints each step's wall time and stops at the
first failure. It commits nothing. The commands of the inputs and of the land come from `bake/recipe.py` (one recipe in
code; the baseline reads it too), so this page does not copy them. `--out=DIR` makes a trial (no found refresh, no
push); `--no-found` and `--no-push` leave steps out.

1. The found layer fresh for the change (`tools/found_refresh.sh --map=MAP`, by the found layer's owner).
2. The readings' facts (`bake/facts/transform_facts.py` on the piece store, ADR 0256; a trial writes them into its scratch folder).
3. The settle input: steps 5h and 5 make it from step `3l` and `3r` pieces (`bake/room_rules/settle_input.py`); no step writes it.
4. The edge step is Python (ADR 0295): `bake/edges/transform_edges.py` with `bake/edges/per_room.py`. It runs after the rooms layout step, reads the
   layout pieces and writes `edges.json.gz`; there is no Godot producer. The Godot steps after it read a door's look through
   `src/shared/map/edge_doors.gd`.
4. The edge table reads no land (FEAT.517; the user, 2026-12-05: "Lets try to break it and make the map reproducible"): the edge step
   (`bake/edges/transform_edges.py`) loads the map and the overlays only; each record that asks the land (LandAsk: a river's bank, a water room's
   side onto land, a shore onto the sea) is listed under every answer (`land_if`). Step 5 lays the land by that table; after it
   `bake/edge_land/transform_edge_land.py` (release step 6e) answers them: the bank, land and sea questions from the `side_bank` and `land_cells` pieces of
   step 5 (the planes stage's end puts both, `bake/edge_land/land_cells_step.py` and `bake/edge_land/side_banks.py`; `tools/preview_bake.sh`,
   which runs no planes stage, runs `bake.edge_land.side_banks` as its own step), the rock face from the layout on that land (`bake/edge_land/answers.py` `faces()`);
   puts `land_answer` pieces in the store: 6c and 7 read them with the edge table (`answered_edges.load_answered()`), 6w and 8s alone, for a layout asks no door. Before, the step read the last release's land.
4. The land is laid once (BAKE.102, ADR 0523). Step 5 is the only writer of the land's files and of the pieces later steps take from it
   (`world_bake.hand_over()`: the surface's inputs for 7p, `world.json` and `surface.json` for the paint, the cover and the sides, the story's receipt book). No later step solves or changes the land.
   Step 7 (`bake/edge_land/answered_sides.py`) opens no land grid: it writes the edge table with the land's answers (`edges.json.gz`, its twin `edges.var` and a piece for 7s and 7k)
   and the side plan composed on it (`sides.json`), from the answers (6e), the building fronts, and two kinds step 5 puts at its end (`bake/land/side_ground.py`):
   `side_ground`, a room's floor, landform, hill and storey as the side plan's rules read them, and `coarse_mark`, the edges a coarse body stands under.
   The side plan of step 5 lies on the edge table before the answers and shapes the land (a question asked apart, `bake/side_pieces/land_sides.py`: a change of its code that leaves the answer the same does not wake the land); step 7's, with the banks and shores answered, is what the sides are built by.
   The ledges are not part of the land bake: step 8s plans each course on the final land (`bake/ways/ground_between.py`, FIX.1305).
   Both side plans need the same ridges: the coarse bodies and the side plan read the desolation record,
   which `bake/surface/desolation.py` `record()` makes from the map, the two readings files and `data/vocab/desolation_words.json`
   alone, so steps 5 and 7 and every other reader (building fronts, the cover step) hold the same record of this bake.
5. `python3 -m bake.tools.verify <release folder>` checks the finished folder (`bake/tools/verify.py`; made-up cases in `--check`).
6. `found land` (`python3 -m bake.layout.transform_layout step --map=MAP --in=LAND_DIR --out=DIR`, Python (`bake/layout/transform_layout.py`) on the bake's
   folder, also in a trial): lays the map out once as the game draws it, found.json's spaces each at the seat it finds beside
   its front room (a way's spots are the way records'); the
   step puts it into the piece store, read-on-write, one piece a room, a space, a room's ground record and a field of the layout
   (`bake/layout/baked_layout.py`; FEAT.586). The ground owners and the verify's layout check read those pieces. `python3 -m
   bake.layout.transform_layout export --out=DIR` then writes the game's `layout.var` from the pieces: a row file (`bake/layout/layout_rows.py`, native values, binary only, no JSON beside
   it) whose ground records the game reads a room at a time (`MapLayout.ground_record()`),
   and step 9 (`python3 -m bake.bake_inputs release 9/in --out=9/out`) writes the release's manifest and the game's twins of its JSON files
   into its own out/ (its inputs are those the runner summed for step 5, `done.json` `sources`). Step 10 verifies 10/in and stamps it into 10/out/verified.json; step 11
   places 11/in (every release file linked from its last writer) into data/world. Each can be run alone again by that command. found.json holds
   nothing of the land: there is no found refresh after the bake.
7. `tools/store.sh push` stores the new world pack (`packs/world-<id8>`) and the grid, and rewrites `data/store.json`;
   commit it with the files `python3 -m bake.bake_inputs commits` names (`world.json`, `massifs.json`, `steps.json`, `manifest.json`, ...).

The Arda inputs are `python3 tools/store_paths.py arda` (the store checkout's `arda/`; `world_bake.py --arda` overrides it).
`bake/baseline.sh full` runs the release's settings in one run (`recipe.py` tier `baseline-full`); the release's steps are
`release.sh`'s, and no check runs them against it yet.

### The release steps, one by one (measured 2026-12-12)

Every step runs in its own folder under the work folder (ADR 0346): it reads only its `in/` (links to earlier steps' `out/`) and the
piece kinds it declares, and writes only its `out/` and the kinds it owns (one writer per kind). Data only goes forward. Found refresh (`tools/found_refresh.sh`) and `tools/readings_sides.py` are authoring tools run before committing (ADR 0352); `release.sh --run` checks both read-only via `bake.layout_py.found_fresh` before `begin` (found.json's stamps against the rules hash and the shipped layers' fingerprints taken now). Steps 11 (place into `data/world`) and 12 (push the store) are outside the folder rule.

Times: the cold bake of 2026-12-12 (`bake.step_folders try-all`, an empty store, arch, 3898 s in all). "Run" is the step's own command;
the folder check after it is 0.4-5 s. A Godot step's time includes its wait for a Godot slot.

| Step | What it does | Engine | Reads (steps; store kinds) | Writes | Run |
|---|---|---|---|---|---|
| 1m | the area masks on MMapper's graph (FEAT.607) | Python | store room.pm | store area_mask | 0.8 s (measured outside the runner) |
| 1r | the relief reading, checked against this map's rooms | Python | 1m (store) | store `relief` | 3.3 s |
| 2 | reading facts: what each room's text says | Python | store 2 | store `fact`, 2 kinds | 14.0 s |
| 2p | people: who built each room | Python | store 2 | people.json/var, 2 kinds | 6.2 s |
| props | which props every room gets: the readings, the registry, the word rules (a Python port of `RoomProps.derive()`), the flag sets and the hand layers | Python, whole map | store: room.rr, reading, entry, people | 3 piece kinds (`props_room`, `props_room_why`, `props_report`), no file | 22 s whole, 3 s unchanged |
| 3l | rooms layout: the layout the room facts read; front stairs (the layout port in Python, FEAT.599: bake/layout_py layers 1-9, then layout_emit) | Python, whole map | 2p; store: room, exit, cell, entry, people, props_room | front_stairs.json/var, 6 kinds | 61 s (Godot: 115.9 s) |
| 1t | terrain facts of this map and its area masks | Python | store 1m `area_mask`, 3l `layout_elevation` | store `terrain_fact`, `terrain_fact_area` | 2.4 s |
| 3 | edges: every side of every room one edge with its kind | Python | store 7 | store 14 kinds (no file) | 812.8 s |
| 3r | rooms: every room's facts | Python, parallel | store 3 | rooms.json.gz/var, 3 kinds | 53.0 s |
| 3y | verify the edges and the doors; a fault stops the bake before the land | Python | store (edge, door, edge_land) | verdict pieces | not timed |
| 5 | the land, laid once: heights, surface, planes and faces, banks, side land; the pieces later steps read of it | Python, parallel tiles | store begin (`room`) 2 2p 3 3l 3r 5h | 40 land files (88 MB), 66 kinds | 745.4 s |
| 6e | edges on the land: the edge table answered by step 5's land | Python | store 2p props 3l 3 5 | 5 kinds (no file) | 92.8 s as Godot |
| 6c | the cave shell's rooms and frames | Python | store begin (`room`) 3 6e | 2 kinds | 7.7 s |
| 6w | the land's layout, then every way end on it | Python | store 2p props 3l 5 6e 6c | 7 kinds | 227.6 s as Godot |
| 7 | the edge table with the land's answers, and the side plan on it; opens no land grid (BAKE.102) | Python | store begin (`room`) 3 5 6e | edges.json.gz/var, sides.json, `world_edges` | 68 s |
| 7p | the paint on the final plates, the walks' ends on the final land | Python | 5; store 3 (side rows, exit doors, room ids) 5 (surface's inputs, constraints) | paint.bin, paint_ways.bin, corridors.bin; paint.world kinds, paint.secret | |
| 7v | the ways through a gem's ring gate | Python | store 5 (surface.json) 6e (sides) | way_gate | |
| 7c | the cover map, the ground field and the final world.json (the paint's fields merged) | Python | 5; store 2p (props_room) 5 7p (paint.world.entry) | cover.bin/json, ground_field.bin, world.json/var; cover_field.world kinds | |
| 7y | verify the land: every check whose files are finished here; a fault stops the bake | Python | 5 7 7p 7c; the hand's places and side lines | verdict pieces | 53 s |
| 7s | the side pieces, the frames' land, the way walls, the hand lines' sides in the receipt book | Python | 5 7; store 2p 5 6c 7 (edge table, shell, receipt book) | side_pieces.bin, side_ways.json.gz, frame_land.bin; side kinds, way_wall, receipt book | |
| 7sy | verify the sides: the frames' water, the hidden doors, what stands on the land; counts of the sides nothing holds | Python | 5 7 7c 7s | verdict pieces | not timed; its checks take 13 s one by one |
| 7k | the cave shell and the play zones | Python, parallel | store 6e 6w 7 7v 7s (edge table, way ends, sides, gates, walls) | cave_shell.bin, play_zones(_cave).json, play_zones.var; shell way kinds | |
| 7ky | verify the caves: each cave room in its owner's stone | Python | 7, 7k | verdict pieces | not timed; 5 s alone |
| 8s | the ground ways seated on the final land, every way's heights | Python | 5 7c; store 2p props 3l 6e 6c 6w 7k | 8 kinds | 201.0 s as Godot |
| 8w | the game's way records from the pieces, the hand receipts | Python | 5; store 12 | ways.json.gz/var, hand_receipts.json | 5.7 s |
| 8 | found land: the layout into the store | Python | 5 7 7p 7c 7s 8w; store begin (`room`, `entry`) 2p props 3l 6c | overlay.var, 4 kinds | 102.1 s as Godot |
| 8o | who draws the ground at every point | Python | 5 7c 7s; store 7 8 | ground_owners.json.gz | 4.6 s |
| 8i | the land's inputs: country, regions' rock, owned cells, palette | Python | 5 7c 7s; store 7 8 | land_inputs.bin, 6 kinds | 10.3 s |
| 8x | the game's layout binary from the store | Python | store 4 | layout.var, room_rows.bin, 1 kind | 7.5 s |
| 8y | verify the ways, the hand receipts, the layout and the standing houses, before the first Godot step | Python | 3r 5 7 7c 7k 8w 8x; store (layout) | verdict pieces | not timed |
| 8g | the far land's ground rasters as the far draw binds them: grounds, roads, offsets, cover cells, room mask (the game's GroundRaster) | Godot | 5 7c; store 8 | 2 kinds | |
| 8f | the far levels drawn and packed: the planner keys every tile by the bytes the far shader samples in its footprint (the stored rasters, heights, classes, sea mask, faces, land layers, its field picture) and Godot draws only the tiles whose bytes changed or have no kept draw on this driver; `python3 -m bake.far.far_levels --plan --in=DIR` lists them with the parts and rooms that changed, drawing nothing | Godot | 5 7c 7s; store 7 7p 8 8i 8g | far_levels.0-3.bin, 21 kinds | 367.9 s |
| 8n | the near land as place pictures: materials, water, ways, tone and marks of every near tile, with the patches of the secret walks and the miniatures | Python | store 7p 8 8i 8g 8f | land_place.N.bin, 6 kinds | not timed |
| 8t | the rooms' ground and trees produced where their input changed | Godot shards | 3r 5 7 7c 7s 7k 8w 8 8x, features.json.gz; store 3r | 6 kinds | 177.0 s |
| 8tp | the room tiles packed where a room changed | Python | store 3 | 3 kinds | 38.4 s |
| 8te | room_tiles.bin from the store | Python | store 4 | room_tiles.bin | 0.7 s |
| 8r | what every room's walls are made of while nothing is found | Godot | 3r 5 7 7c 7s 8 8w 8x | wall_facts.bin | 46 s by hand |
| 8u | the floor pictures of the rooms with a road, a border or a shore, drawn offline | Python (Mesa) | store 1 | 1 kind | not timed |
| 8ue | floor_pictures.bin from the store | Python | store 1 | floor_pictures.bin | not timed |
| 9 | the release's manifest and the game's binary twins of its JSON files | Python | every release file | manifest.json | 6.8 s |
| 10 | verify the release: the far levels, the place pictures and the manifest; every earlier verdict read back | Python | every release file, 9; store 3 3y 7p 7y 7sy 7ky 8s 8 8i 8x 8f 8n 8y | verified.json | 18 s before its checks moved |

In that run step 7 laid the whole land a second time for the ledges' notches (645.2 s with the steps 7p to 7k in it, cold); BAKE.102 took that pass away, and FEAT.604 had made the steps
after it (7p 7v 7c 7y 7s 7sy 7k 7ky) steps of their own. Which step writes a world file says `bake/recipe.py world_file()`. Four steps run Godot (8g, 8f, 8t, 8r); the rest are Python. 3y, 6c, 6w, 7v, 7y, 7sy, 7ky, 8s, 8y, 8g, 8t and 8tp write only pieces.
The verify stands in six steps (3y 7y 7sy 7ky 8y 10), each behind the last writer of what its checks read: `STAGES` in `bake/verification/checks.py`. A red
check stops the bake at its step. The three
longest (3, 5, 8f) are more than half of the bake. The end results: the release files in `data/world` (step 11), manifest.json,
verified.json, and the pieces pushed with the store (step 12).

```
map -> bake begin (cell, room, exit, reading into the store)
  1m (store) -> 1r      2p -> props -> 3l -> 1t, 3, 3r      2 (store)
  1m 1r 1t 2 2p 3 3l 3r -> 5 (the land) -> 6e -> 6c -> 6w
  3 5 6e -> 7 (answered edges, side plan)      5 -> 7p -> 7c      5 6e -> 7v
  5 7 7p 7c -> 7y (verify the land)            5 6c 7 -> 7s -> 7k (with 6e 6w 7v)
  5 7c and the pieces of 3l..7k -> 8s -> 8w -> 8 -> 8x, 8o, 8i, 8g -> 8f (with 5 7 7c 7p 7s) -> 8n
  3r 5 7 7c 7s 7k 8w 8 8x -> 8t -> 8tp -> 8te      7s -> 8c -> 8ce
  3r 5 7 7c 7s 8 8w 8x -> 8r
  all release files -> 9 manifest -> 10 verify -> 11 place into data/world -> 12 store push
```

### The release folder

Every step runs in its own folder of one scratch folder (`$SCRATCH/release-bake.*`), `bake/step_folders.py` (the user, 2026-12-11:
"They NEVER read outside of them, they NEVER write outside of them"): `<work>/<tag>/in/` holds relative links to the earlier steps' files
the step declares (`bake/recipe.py` `Code.reads`; read-only), `out/` what it writes (`Code.writes`; read-only once checked), `tmp/` its
scratch (`BAKE_STEP_SCRATCH`, `paths.scratch()`), `step.log` and `done.json`. After every step the runner fails it, naming the file, when
it changed anything of the work folder outside its own folder or anything under `data/`, left an undeclared name in `out/` or missed a
declared one, wrote a piece kind it does not declare (the store's journal), or (a Python step, from its record) read a file of another
step's folder or a release output under `data/world`. Steps 1, 1s, 11 and 12 are outside the rule: they write committed files, place
the release (11 copies from its `in/`, the one copy) or push. Nothing under `data/world` is written while the bake runs; after the
verify, `bake/place.py` copies the release's files into a `.next` folder inside `data/world` (emptied first) and renames them in one by
one, `manifest.json` and `verified.json` last (`verified.json` of the old world goes first): a world stopped half way has no stamp, which
`tools/store_check.py world-pending` refuses. No derived file is made outside a step (the user, 12-12: "You have a slice in time ... you
check it out and build baked world out of it"): step 1m puts the area masks into the store (`area_mask` pieces, from
MMapper's graph and `pandora_areas.json` alone, FEAT.607; no step reads the Pandora map), and the knowledge layer's map-bound files are steps
1t (the terrain facts, Python on the store's pieces, after 3l whose `layout_elevation` pieces it reads) and 1r (the relief reading, a
committed reading, checked by the rooms it names), each declaring its sources (`Code.sources`: the map, files under the project; their bytes are part
of `done.json`, so a map edit runs them again). A file of `keyed_table.TABLES` read through `keyed_table.load()` counts by the parts the step read (`<file>#<section>/...` in the
`data` of its `done.json`), so another field leaves the step asleep. A step that opens the map or a hand layer (`overlay_defaults.DEFAULTS`), itself or through a kept result, and declares it in no way
(`entry` or map pieces, `Code.sources`, `Code.data`) stops with the file's name (`step_folders.watches()`); its `done.json` lists the opened ones under `layers`.
What a Godot process opens is not recorded. Steps 1t, 1r and 5h read the masks from the store, step 5h the facts (`terrain_fact` pieces) and the relief too. 1t refuses a store
whose 3l did not stamp the producer schema in its `layout_room` meta piece. The facts are pieces of the store, no file, and are not committed. A successful run moves its scratch folder under `<scratch>/bake-kept`. A failed one is kept for its resume
(below), and never places or pushes. Every step's log is kept in `<storage>/bake-logs/<stamp>-<target>/` (the newest five), on success
and failure, its last line the step's user and system seconds, workers included (`bake/shared/step_record.py`, which also turns off numpy's wish
for huge pages for every step, PERF.170); a run the kernel killed leaves its scratch folder, which the next release removes under the bake lock before it starts.

### Resume of a failed bake

The user, 2026-12-09: "Every step is SINGLE, every step is RESUMABLE"; 2026-12-11: "All i was trying to do were clean restarts". Each
step has a tag, `[TAG]` in the dry run and its folder `<work>/<TAG>/`: `bake/recipe.py` `RELEASE_STEPS`, the one table, in run order,
each tag with the code its command runs and what it reads and writes.

- **Start or resume.** Use `python3 -m bake.step_folders try-all --work=DIR` to run through verification.
  Supply `--to=TAG` to stop there. Use the same checkout, piece store, map and work directory to resume.
  A new empty work directory inherits the last successful run of that store if available. Each step still
  checks its own inputs and outputs. A directory with any prior progress keeps its own records.
- **Recalculate one step.** Use `python3 -m bake.step_folders recalculate --work=DIR --step=3` for edges.
  Only that step loses its completion and transformer records. Downstream records remain, and the next
  ordinary resume compares the outputs each consumer uses. A stale prerequisite stops the command before
  it forgets any step.
- **Recalculate a suffix.** Use `python3 -m bake.step_folders recalculate --work=DIR --from=3` for edges
  through verification. Recalculation forgets the selected transformer cursors and checkpoints and disables
  the persistent call cache. It retains the earlier steps' inputs. Neither recalculation command places or
  pushes a release. After an interruption use ordinary resume, which preserves completed work.
- **Done.** The receipt records the store identity, declarations, code, data, knobs, arguments, file links
  and store sequences. A file link depends only on the linked output's digest. The manifest also depends
  on the earlier steps' code and data records. A transformer can filter changed keys by its declared
  interests. When the receipt holds, the runner skips starting the command. See ADR 0362.
- **Kept.** A failed `release.sh --run` moves its work folder into `<scratch>/bake-failed/<when>-<target>/` and writes `failed.json`
  (the failed step, the commit, the argv); its last line prints the resume command. `--kept-record=FILE` also writes the folder's path
  into FILE. Kept runs older than three days, and all but the newest three, go at the next `--run`.
- **Resumed.** `bake/release.sh --run --resume=DIR [the same options]` runs the steps of DIR again, each skipped when done.
  `--from=TAG` removes TAG's folder and the later folders. The store keeps its transformer cursors. `--from=TAG --manual` (the operator's override) also takes every step before TAG that finished in DIR as it is, printing the
  reason it would run again.
- **Looked ahead.** After a red step `release.sh` starts `bake/look_ahead.py` on the kept run and ends (BAKE.173). It copies the piece store
  and the run folder into `<storage>/look-ahead/<run>/copy/` under the bake lock, lets the lock go, and runs the red step and every later one
  up to the verify there, in one `bwrap` that can write only that folder and the Godot slots; `.godot` and the shared caches lie under an
  overlay. What it saw grows in `<storage>/look-ahead/<run>/faults.txt`: `RED` (the step's own judgement, told and passed), `CRASHED`, `left
  out` (it reads what a crashed step never made) or `held`, and which of them read the first red one. Each verify then judges only those of
  its checks whose files are there (`verify --absent`). The copy is deleted at the end; the list goes to the coordinator on the board. It never
  starts when nothing judged lies behind the fault (up to step 5, or 10), after a stop, for a trial, with less than 20 GB of disk left after
  the copy, or short of memory; the log says which. The next `release.sh --run`, `land_package.sh` or `land.sh` that tests or bakes ends it
  as soon as its turn comes (`python3 -m bake.look_ahead stop`), so with a package in the queue the list stays short. Its steps read the
  checkout as it is: the list says when that changed meanwhile. The resume knows nothing of it.
- **Tried before.** `python3 -m bake.look_ahead trial --store=FILE` (BAKE.191) looks at a merge before its bake, in the same sandbox and with the
  same list, without a failed run: it copies the store alone (under the bake lock: a bake that starts then waits for the copy) and begins there as a release
  does, so the steps the last good run finished and nothing woke are not run, also when the merge's map lies at another path. Where that run's
  folder is gone every step runs, and the list says so. It asks release.sh's map-lineage, map-bound and found-fresh checks first; whether the
  baking machine draws far levels and its worktree is ready it does not ask. It waits for the end, prints the list and exits 1 when a step did not hold, 75 when it was refused (a package or a
  bake runs, no store, no room). With a red step its copy stays until the next landing, bake or trial; `--go-on` begins in it again after a
  mend and refuses when the store has moved since. When it may run: docs/manual/landing.md, "No routine trial bakes".
- **Try one step.** `python3 -m bake.step_folders try TAG --work=DIR` runs one step as release.sh would, its in/ from DIR's earlier steps.

`tools/land.sh --bake --bake-resume=DIR [--bake-from=TAG [--bake-manual]]` passes the resume on, `--bake-record=FILE` the record;
`tools/land_package.sh --resume [--bake-from=TAG [--bake-manual]]` uses both (docs/manual/landing.md, "Resume").

**A step's code key (A4).** Every step of the piece store takes its code key from one table, `manifest.STEP_CODE` (`step_code()`:
the import graph of its entry modules, docstrings and comments left out, its Godot reach and data files where it has them); `Dirty`
refuses a step without a row, a dotted step takes its prefix's row (`planes.land.join.banks`: `planes`). A step's graph never reaches
`bake/tools/` (the bake-only tools: a change there bakes nothing). A check is not a step: the verdict cache of a check (the release
verify's) takes its key from a second table, `manifest.TOOL_CODE` (`tool_code()`, the same rows), whose graphs may hold bake tools; a
name has a row in exactly one of the two tables, and a change of a check's own file moves its key and no step's.

**The Godot reach (BAKE.10 C3, G1).** The Godot steps' code is the full static reach of their entry scripts
(`manifest.godot_reach()`: class names, `extends`, `preload`/`load` literals at every level, autoloads, `project.godot`), its own gate kind
`godot` beside `bake`; `tests/test_godot_reach.py` fails when a script in it loads by a computed path it cannot follow (`ALLOWED` names
the asset loaders). Since 2026-12-27 (the user, BAKE.234), what **asks** for a bake (`bake/needs.py` `asks_for_bake()`, `why_asked()`): a change
under `bake/`, in the game's GDScript a step runs (`src/`), in `data/` or of the engine, and an asset the bake refers to that was
added or removed. An asset edited in place, `native/`, `project.godot` and `run.sh` land without one; the steps' records still hold
them, so the next bake makes again what they changed.

Where a change counts: each input is tagged with the stage that first opens it (`manifest.INPUTS`, audited 2026-10-30 by an `open`
hook reading the stage off the stack). The story passes bake read..fine_field before the bake and hand it their floor shifts from
`read` on, and a snapshot keeps its shifts, so an input first opened in read..fine_field (regions, the hand layers, the knowledge
layer) counts from `read`; the ones that start later are the planes stage's (massifs, features, the readings' places and skies, the
readings and every overlay's hand sides for the side kinds, barrier words, sides_hand, readings_place) and the census (write). A module only the planes stage imports is the planes step's code (`manifest.CODE_STOP`); any other bake
code counts from `read`.

The tiles (FEAT.517, the reshaping's final merge; FEAT.163's keep folders, touched area and heights seal are deleted). The store is
always on (the release passes world_bake `--tile-pieces`, `bake/recipe.py`, `bake/shared/tile_keep.py`): every tiled step is pieces of the bake store: the surface's
tiles, borders, bands, courses, networks and land blocks (`bake/shared/surface_pieces.py`), the planes and paint tiles (`bake/shared/tile_pieces.py`), the
side pieces' keys (`bake/side_pieces/side_keys.py`). A part is read back where the hash of what it reads is unchanged and computed again where it
changed: never by a tolerance, a touched area or a file's hash. Every global solve starts clean (the user, 2026-12-05: "we always start
clean, from clean inputs"), so an incremental release is byte-equal to a cold one; no solve state is stored.

A trial: `bake/release.sh --out=DIR` (nothing in `data/world` changes). A draft area, one setting of an area or the land without an area: the same
in a scratch checkout, with `draft` in its `data/world/pandora_areas.json` or the setting in its `data/world/bake.json` changed.

### The preview bake (FEAT.222)

What a worker runs to look at a map or bake edit, instead of a full trial: `tools/preview_bake.sh` (the commands:
[tests and gates](../manual/tests-and-gates.md#preview_bakesh-the-one-trial-bake); how to preview a map edit:
[map edits](mapedit-process.md#how-to-preview-an-edit)). It bakes into the worktree's scratch (`$SCRATCH/preview-<worktree>`, one complete
bake folder, the client reads it with `MUME_WORLD_FINE`), builds on what is kept, and leaves out the found refresh, the store push, every
census and every suite. Then ONE look, the one the caller names: `--then=<smoke>` or `--then=capture[:ROOMS[:DIR]]` (off screen).
`--verify` on the same output later runs `bake/tools/verify.py` and the map tier; the full checks stay with the landing package.

What it bakes (by default what `bake/needs.py` says, or `--steps=`):

| Step | What runs | Limited to the edit? |
|---|---|---|
| land (any input: a hand layer, `layout_hand.json`, a height statement; bake code) | `release.sh --run --out=OUT --no-verify`, placed into OUT | **By the store.** Every stage runs; the tiled steps inside it compute only the parts whose inputs changed (FEAT.517). The inputs (reading facts, the Godot settle and census, the edge table), found land and the manifest run every time and map-wide. |
| edges (the edge step's code, a door or side kind) | `python3 -m bake.edges.transform_edges` into OUT (the Python step on the piece store, ADR 0257 and 0295; `tools/edges_bake.sh` runs the same by hand), then the shipped land's coarse marks carried onto it (`python3 -m bake.coarse_plan.coarse_bodies carry`) | **Yes, per change** (FEAT.517 C): the step reads the `layout_room` and `layout_space` pieces the rooms layout wrote and decides again only the records an edit reaches (the room, the cells around it, its exits' targets and sources, the rooms sharing a record; `bake/edges/per_room.py`). Each record keeps the reads it made, so a changed input wakes the records that read it and no others. A new store, a code key change or a change to a layer section that no room owns runs the whole map. The store's journal names the pieces that changed. |
| sides (side rules, `bake/side_*`) | `python3 -m bake.side_pieces.side_compose` and `bake.side_pieces.side_pieces` on OUT's edge table | **No**: map-wide, about a minute. It composes on heights.json's floors (the release, inside the land bake, on the fine grid's), so its `side_pieces.bin` is close to, not byte-equal with, a release's. |
| props | refused: it is release step `props` (`bake/props/`, FEAT.606), pieces in the store; no preview of its own | — |

`--area=NAME` (an MMapper `<area>`, its rooms) names the capture's rooms; it narrows no step. A light preview (edges, sides) keeps the shipped land and its coarse bodies: an edit that
must move land (a body, a height, a moved room) needs the land step, which `bake/needs.py` picks for any input.

Measured on the desktop (2026-11-10, other sessions' gates running beside it): the whole edge step 219 s (195 s inside Godot), the
side compose 9 s, the side pieces 51-54 s, a smoke 6 s: a light preview 3-5
minutes. The land step (desktop, 2026-11-10, when the land was still laid in two stages, another session's gates beside it; per step: reading facts, settle and census, edges,
stage 1, ledges, stage 2, found land, manifest):

| Edit | Land step | Per step (s) | Capture |
|---|---|---|---|
| HS.20 (8260) 124.5 -> 125.0, the kept trial's first run (seeded from the release's keep: full) | 1210 s | 6, 27, 257, 559, 20, 318, 18, 5 | 68 s (after 1308 s queued behind a landing package): 2590 s in all |
| 110531 x 68.25 -> 68.5 in layout_hand.json (a moved room: full) | 1138 s | 6, 20, 198, 541, 20, 318, 18, 4 | 40 s (after 1308 s queued behind a landing package): 2490 s in all |
| HS.20 again, the only change since the kept trial (the heights-only fast path) | 1053 s | 6, 20, 217, 466, 20, 281, 19, 4 | none: 1053 s in all |

So a land preview is 18-20 minutes whatever the edit, plus the look (a capture about a minute, a smoke seconds) and any wait for a
landing package's Godot. The heights-only path saved only about 2 minutes: the edge step and most of both stages stayed map-wide.

### A trial bake's folder

A bake is one folder (`src/shared/map/bake_folder.gd`): under `MUME_WORLD_FINE=DIR` every bake file (world.json, the files it
names, heights.json for the floors and the story, massifs.json, sea_mask.json) is read from DIR, never some from
data/world. DIR is a complete bake as `world_bake.py --out` writes it; a file it lacks is left out, not borrowed.
`INDEMMA_HEIGHTS=off` is the story off (the Godot inputs of a bake); it names no other file. `tests/bake_folder_smoke.gd` holds
the readers to the folder, `tests/architecture_smoke.gd` (`bake_read`) every bake file name to `BakeFolder`.

### The room tiles steps

Release steps 8t (produce), 8tp (packed) and 8te (export), after the far levels; see `docs/current/bake-steps.md`, "Room tiles".
The producer is the game's own (`src/shared/rooms`: RoomFloor, GroundProducer, DressingSite) run in headless shards over the
release's baked world, with a RecordingKnowledge (every way known, each question it was asked kept with its answer). The
per-room dirty set is the `room_tiles.in` pieces compared read-on-write; Godot gets the stored stamps and produces only the
rooms whose stamp differs. No JSON between the stages: the stamps go in and the rooms come out as Variant bytes in the
step's hand-over home (ADR 0328).

## Steps start clean

Steps start clean, from clean inputs (the user, 2026-12-05: "we always start clean, from clean inputs"): no solve starts from an earlier
bake's answer as a first guess. A result read back under an exact key of all its true inputs (the code that makes it, every input value
and file it reads, the knobs) is no warm start: it is the result the step would compute, so a bake of unchanged inputs replays in
seconds (PERF.79) and an edit re-runs only what its key holds. The kept results: the store's pieces (`bake/shared/store.py`), the story cache
(`bake/shared/story_cache.py`), the call cache (`bake/shared/call_cache.py`), step 5's stamped grid and solved surface
(`bake/shared/surface_resume.py`), the land's answers of the edges (`bake/edge_land/transform_edge_land.py`). A key that leaves out a true
input is a bug of that key, never a reason to start a step from the last bake. A kept state's key holds its code with the C and C++
kernels (`manifest.code_and_kernels()`) and the handed values, and beside it the data files its own making read, also in forked workers, at
an import or out of a memo (`surface_resume.making()`, `reads.making_fingerprint()`), checked with `reads.unchanged()` before a read back, as
the height windows' pieces do. A file only the bake before it read is no part of it: what came of that file is a handed value, so a changed
hand layer whose values stay the same refuses nothing. The story cache's key does not hold every value handed to its passes, so its list
also names what the process read before them (`reads.data_fingerprint()`).

## Determinism and the baseline harness

- `world_bake.py` re-executes itself with `PYTHONHASHSEED=0`; `surface_bake.py` pins it too (`pin_hash_seed()`), and the
  planes stage sets it.
- Tiles are solved in a fixed order in float64, rounded to float16 once; noise is the hashed lattice.
- Environment: every `PF_`/`BAKE_`/`MUME_BAKE_` name is read through `bake.shared.common.env()` (tests/test_bake_knobs.py parses the tools for another), the set ones are in the manifest's `knobs`, and `release.sh`/`baseline.sh` refuse to run with any `PF_*` set. The surface's fork context is `ctx.SurfaceContext` (`snapshot()`/`install()`, no `__dict__` surgery). `tests.test_bake_speedups.SurfaceWorkers` bakes a small surface with 1 and 4 processes and expects equal bytes (they are, so the resume key (`surface_resume.parts_of`) holds no worker count: a resume made with other workers hits).
- `planes_tuning` (`bake.json`): the planes stage's tuning numbers (`step_stay`, the `wall_*` numbers of an agreed word wall, `fact_amount`, the soft pull of a stated height), read by `bake/shared/grid.py planes_tuning()` into `TUNING`. They were `PF_*` names read from the shell; now they are an input of the bake like the rest of the recipe, so a change moves the manifest's input hash and the planes stage, and a shell cannot change a bake.
- Compare bakes only with the same `--surface-workers` (`MUME_BAKE_WORKERS` in the harness, 8). `BAKE_JOBS` (the planes tiles'
  processes) changes no byte; nor does the story solve's C kernel (`MUME_BAKE_NATIVE=off` runs every kernel's Python loop; `tests.test_bake_speedups` holds them equal).

`bake/baseline.sh` (task record `docs/tasks/optimize/B0.md`) shows a refactor changes no byte:

| Command | What |
|---|---|
| `baseline.sh freeze [--force]` | Frozen inputs (map, settle, census, reading facts, Arda path) into `<storage>/bake-baseline/inputs-<sha8>/` |
| `baseline.sh ref fast\|full` | The reference bake of a tier |
| `baseline.sh check fast\|full` | bake into scratch, the verify, compare with the reference |
| `baseline.sh run fast\|full OUT` | Bake the frozen inputs into `OUT/world` |
| `python3 -m bake.tools.compare A B` | Any two bake dirs: exit 0 equal, 1 differ |

- fast: step 5h, then `--surface quick --planes-faces off --surface-dump OUT/inputs.pkl`.
- full: step 5h, then the release flags.
- `compare.py` hashes every `*.bin`, and loads every `*.json(.gz)` without run-varying keys (`timings`, `seconds`,
  `made`, `cg_*`, run paths) before comparing.
- `MUME_BAKE_BASELINE` moves the store; `MUME_BAKE_INPUTS=<sha8>` picks other frozen inputs.

## Timings

Measured in B0 (`docs/tasks/optimize/B0.md`) at nice 19 with 8 surface workers.

| Run | Wall |
|---|---|
| freeze (terrain facts + 2 headless Godot runs) | 28 s |
| fast bake | 165-166 s |
| full (release) bake | 668-675 s, the planes stage about 6 of the 11 minutes (61 tiles) |

Two runs of each tier gave identical bytes (fast: 18 files, full: 25).

B7 (`docs/tasks/optimize/B7.md`) made the same bytes faster: the Arda cache (about 8 s a story pass), an exact numpy
`window_extreme`, and in the planes stage the tiles' world files kept in memory and written once, each tile's constraints built once,
`box_radii` kept per size and the large JSON written with `json.dumps` (the stage about 410 s to 280 s on the frozen inputs).

### Stage snapshots: proof and timings (FEAT.94, 2026-10-23)

On the desktop (12 cores, nice from machine.conf, 8 surface workers), the full tier's flags on the frozen inputs e04fe9f8, branch
`db/agent-efficiency-cde` 206136f03 (`storage/tmp/feat94/proof.txt`):

| Run | Wall | Result (`bake/tools/compare.py`) |
|---|---|---|
| full bake, no snapshots | 652 s | the reference |
| full bake with `--snapshots` (13 snapshots, 2.9 GB, written in about 5 s together) | 642 s | EQUAL to the reference (24 files) |
| `--from-stage=planes` | 266 s | EQUAL |
| `--from-stage=write` | 258 s | EQUAL |
| `--from-stage=fine_field` | 424 s | EQUAL |
| `--from-stage=land` | 411 s | EQUAL |
| `--from-stage=solve` | 450 s | EQUAL |
| `--from-stage=fit` | 513 s | EQUAL |

A fix loop on the planes stage (the pits, the faces, the join) is 266 s instead of 642 s for the bake (the release recipe's bake,
then in two stages, was longer still); a surface fix 424 s; placing a fault 73 s instead of reading the pipeline.

Where the cores go (the snapshot run's `since_last_snapshot`: CPU seconds of the process and its reaped workers over wall seconds):

| Part | Wall | Cores |
|---|---|---|
| two story trial passes (read to fine_field, surface off) | 159 s | 1 |
| solve | 58 s | 1.0 |
| land | 7 s | 1.0 |
| fine_field: rooms stamped and the mountains' field | 46 s | 1.0 |
| fine_field: the surface (tiles in the fork pool) | 80 s | 3.7 |
| write (height_fine.bin at zstd 19 on 4 threads, the rest) | 24 s | 1.0 |
| planes: tiles (253 tiles one after another) | 221 s | 1.0 |
| planes: massifs, word cliffs, join (beds, pits), contract | 46 s | 1.0-1.8 |

About 560 of the 642 s run on one core of twelve; the planes tiles are the largest share. Not parallelised here (FEAT.94 kept the bytes);
the tiles hand each other the world in memory (B7), so running them side by side needs the joins redone first.

### The faster release (FEAT.107, 2026-10-24)

Release trials (`bake/release.sh --run --no-push --out DIR`) on the desktop (12 cores, NICE 0, other sessions' tests running;
`storage/tmp/bakespeed2/`): main 0196cec3c against perf/bake-speed 3969bac4d, the world files EQUAL (24 files).

| Step | main | branch |
|---|---|---|
| land bake (stage 1) | 670 s | 444 s |
| world bake (stage 2) | 634 s | 254 s |
| the whole release (steps 2-8) | 1356 s | 752 s |

After merging main 6bdefec99: 731 s against main's 1315 s (stage 1 445 / 631 s, stage 2 234 / 633 s), EQUAL.

The cuts, each the same bytes: planes tiles side by side (`BAKE_JOBS`) with their windows built ahead; stage 2 from stage 1's land
snapshot, reading back the stamped grid and the surface up to the notch (gone with the second stage, BAKE.102); the planes stage in a fresh process; the
story solve's sweeps in C (24.5 s to 1.7 s a solve stage, three a release); the mountains' noises once a process and `value_noise` in
uint32; the planes stage's two whole-map constraint builds in `BAKE_WORKERS`; the write stage at zstd 3 when the planes stage rewrites
the file. The planes stage now: tiles about 124 s, word cliffs 19 s, room planes 15 s, the rest about 15 s (`planes_faces.json` `timing`).

## How to verify

| Check | Runs in |
|---|---|
| `python3 -m unittest tests.test_bake_rules tests.test_world_bake tests.test_world_bake_found tests.test_water_bake tests.test_bake_compare tests.test_room_heights tests.test_updown_steps tests.test_massifs tests.test_word_cliffs tests.test_land_features tests.test_water_spikes tests.test_face_line` | `python_unittests` (fast tier, verifier; gate picks by changed tool) |
| `tests/test_readings_sides.py` (`OnTheShippedInputs`) | `python_unittests` |
| `height_invariants_smoke`, `ways_ends_smoke`, `elevation_frames_smoke`, `placement_contract_smoke` | map tier; nightly variant `@full` (placement_contract) |
| `tools/shape_checks.py CENSUS --world=DIR [--compare=OTHER]` | By hand after a rebake |
| `bake/baseline.sh check fast\|full` | Before and after a bake refactor |
| `python3 -m unittest tests.test_bake_snapshots` | `python_unittests` |

## History

- `git show docs-archive-d6:docs/room-bake.md`
- `git show docs-archive-d6:docs/terrain-pandora-plan.md`
- `git show docs-archive-d6:docs/pandora-area-reports.md`
- `git show docs-archive-d6:docs/world-surface.md`
