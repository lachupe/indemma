---
status: current
checked: 2026-12-21
---
# The release bake, step by step

The one page to read to understand the release bake: what goes in, what each step does and why, what is hard, what comes out,
and why the whole thing is as complicated as it is. Every statement here comes from the code on main at the end of 2026-12-13
(`bake/recipe.py`, `bake/step_folders.py`, `bake/release.sh`, `bake/folders.json` and each step's entry module). Where an
older page says otherwise, the code wins; the stale places are listed at the end.

The rules that every step and all bake code keep stand on one page: [the rules of the bake](../contracts/bake-rules.md). This page
describes; that one decides.

Deeper detail lives elsewhere: the land stages' internals in [the bake pipeline](bake-pipeline.md); the plan and the open
work in [the bake track](../plan/bake-track.md); the commands in [found and bake](../manual/found-and-bake.md).

Words used here:

- **step**: one entry of `RELEASE_STEPS` in `bake/recipe.py`, known by its tag (`1m`, `3l`, `7s`...). The tag is a name, not
  a position: the run order is the order of that table (`3l` runs before `1t`).
- **piece**: one value in the bake's piece store, a SQLite file (`bake/shared/store.py`). A piece has a kind (`room_fact`), a
  key (a room, a tile) and exactly one writer step.
- **file**: something a step writes into its `out/` folder. Some files are end results the game reads; others are only
  handed to a later step (an intermediate).
- **cold**: a run with an empty store, so nothing is reused.

## 1. The bake in one page

### What it turns into what

In: the map (our text seed of MMapper's map, `map.conf`), the hand layers and overlays under `data/overlays/`, the data
files under `data/` (vocab, props rules, kits, `bake.json`), Arda's height and GIS data (the store's `arda/`), and the code.

Out: the files the game loads from `data/world/` (the land, water, paint, cover, side pieces, cave shell, ways, layout,
room tiles, far levels and their records), `manifest.json` (what was made from what) and `verified.json` (the verify's
stamp). The store push (step 12) uploads them as the world pack.

In between: [the steps](../contracts/bake-rules.md#9-the-steps), four of which start Godot. A cold release took about 65 minutes on the test machine while the land was laid twice (until BAKE.102); most of it is
four steps (`3` edges, `5h` the heights, `5` the land, `8f` the far levels).

```
found_fresh (read-only freshness check on found.json and readings_sides.json, ADR 0352)
begin (the map, overlays, readings into the store)
  1m 1r 2 2p props 3l 1t 3 3r 3y         inputs: facts, people, props, the layout with no land, edges, rooms
  5                                       the land, laid once
  6e 6c 6w                                asked of the land: edge answers, cave shell members, way ends
  7 7p 7v 7c 7y 7s 7sy 7k 7ky             what stands on it: answered edges, paint, cover, sides, cave shell, and their verifies
  8s 8w 8 8o 8i 8x 8y 8g 8f 8n 8t 8tp 8te 8r  on the final world: ways, layout, ground, far levels, place pictures, room tiles, wall facts
  8u 8ue                                  the floor pictures
  8c 8ce 8m                               the side tiles' rows, the packed room table
  9 10 11 12                              manifest, verify, place into data/world, store push
```

### The runner

`bake/release.sh` lists the steps and their commands. Each step runs through `python3 -m bake.step_folders run TAG`
(`bake/step_folders.py`), which does the same for every step:

1. **Is it done?** `why_not()` (`bake/step_folders.py:695`) reads the step's `done.json` and answers "" (done, skip) or the
   reason to run: not done here, its arguments changed, a knob changed, its sources changed (the map, the data files it
   names), an asset it read changed, its code changed, a step it reads ran again, a piece kind it wrote or read moved, or
   its `out/` lost a file. When all of that holds and only the code of a question the step asks moved
   (`step_record.asked()`), `run` asks that question again and compares: the same answer leaves the step done
   (`bake/step_asks.py`), any other outcome runs it.
2. **Prepare.** `prepare()` (`:366`) empties `<work>/<tag>/`, makes `in/` (read-only relative links to the declared files of
   earlier steps' `out/`, from `Code.reads`), `out/` and `tmp/`, and records a listing of everything outside the folder.
3. **Run.** The command runs with `TMPDIR` and `SCRATCH` set to the step's `tmp/`. A Python step is started through
   `bake/shared/step_record.py`, which records every file it reads. A Godot step is wrapped in `bwrap` (`isolated()`, `:832`):
   the file system read-only, the work folder hidden but for its own folder, `data/world`'s release outputs hidden.
4. **Check.** `check()` (`:486`) fails the step, naming the file, when it changed anything outside its folder or under
   `data/`, left an undeclared file in `out/` or missed a declared one, wrote a piece kind it does not declare, or read
   outside its folder. Then `out/` goes read-only, `tmp/` is removed and `done.json` is written last.

The rule behind this is the user's (ADR 0346): a step reads only its `in/` and the piece kinds it declares, and writes only
its `out/` and the kinds it owns. Data only moves forward. Steps 11 and 12 are outside the rule (`OUTSIDE`): they
place the release or push the store. Found refresh and `readings_sides.py` are authoring tools outside the release (ADR 0352).

A step's `done.json` (`"format": 2`) holds the code it ran (`code`: its record's per-file sums from `bake/shared/code_ran.py`,
the files whose code ran in its process, its forked workers, its memo fills and the Python children it started through the
launcher, with the interpreter unit; never its import graph, ADR 0355), what no run records (`static`, `static_sums()`: the
reach of its Godot scripts with the engine and the shaders' includes, its named files and its rows' data), every `data/` and
`assets/` file it read (`reads`), the knobs, its normalised arguments, the sum of its sources, the `done.json` key of every
step it reads, the seq of every piece kind it read and wrote, and the sums of its `out/`. `why_not()` checks the code, the
static sums and the reads with `ran_moved()`, the one check NEEDS BAKE uses too; a `done.json` of another format runs the step.
`touched` lists what the run used of its row: the files of `in/` it opened, those it only looked for, and the kinds it read. It decides
nothing; `python3 -m bake.tools.step_contract TAG --run=WORK` prints from it what the row names and the run did not use. A run that
took kept results opens less than a run from nothing, so a row is cut only by a run that worked everything out.
Its own `key` is the hash of its `out/` sums and written seqs; later steps compare that.

### Two levels of reuse

- **The step level** (the runner): a done step is not run at all.
- **Inside a step** (the store): a step that runs reuses every piece whose inputs did not change. Three mechanisms do this:
  - the transformer driver (`bake/inputs/transform.py:40`; steps 2, 2p, props, 3l, 3, 3r): wake the calls whose input pieces
    moved since the step's cursor (or every call, for a whole-map step), compute them, put the outputs read-on-write (equal
    bytes change nothing), export;
  - `Dirty` (`bake/shared/dirty.py`): the keys of a kind changed since the step's cursor, or `ALL` when its recorded code
    changed; puts buffered and committed in one transaction, checkpointed every `HOLD_S` (5 s) so a stop keeps what finished;
  - content-keyed tiles inside the land stages (`bake/shared/tile_keep.py`, `surface_pieces.py`, `bake/planes/planes_keep.py`):
    a tile is read back where the hash of what it reads is unchanged; a planes tile's key also names what its neighbours laid in its reach.

Every global solve still starts from clean inputs; a read-back under an exact key is the result the step would compute, not a
warm start (the user, 2026-12-05). So a warm release is byte-equal to a cold one.

### Code sets

Three things answer "did this step's code change", and they are not the same:

- the runner's `ran_moved()`: the release step's own record of the code it ran (below) plus its static Godot reach, for
  `done.json` and for `bake/needs.py` (step 9 copies every step's record into `manifest.json`);
- `manifest.STEP_CODE` (`bake/shared/manifest.py:87`), built from `bake/folders.json` rows: the static Godot reach and data
  of a store step name, used by the transformer driver (`static_code()`);
- `bake/shared/code_ran.py`: the files a step really ran, recorded at run time with `sys.monitoring` (ADR 0314, ADR 0324),
  kept as the step's `.code` piece; `Dirty` and the caches key on it.

`bake/folders.json` also declares every import that crosses from one step's code folder into another's, with its reason.

### Stop, resume, lock

- **Stop**: SIGTERM, SIGINT or SIGHUP to `release.sh` is handed to the running step as SIGTERM; the step commits what it
  finished and ends; the run is kept as failed. A second stop kills the step.
- **Failed run**: kept under `<scratch>/bake-failed/<when>-<target>/` with `failed.json`; the last line prints the resume
  command. A good run is kept under `<scratch>/bake-kept/` (the newest one). A new run takes over the last good run's
  finished steps (`step_folders.inherit()`), then the store's begin writes `.store/begin.json`. A new run that stops before that
  file holds nothing of its own and is removed; a resumed run that ends with no failed step stays where and as it was.
- **Resume**: `bake/release.sh --run --resume=DIR` runs every step again, each skipped when done. `--from=TAG` first
  removes TAG's folder and every later one (`forget()`, `:639`); the store keeps their reuse records, so they replay fast.
  `--cold` (on `step_folders forget` and `try-all`) also makes the store forget those steps' transformers. `--manual` with
  `--from` takes every earlier finished step as it is and prints why it would have run.
- **Lock**: one bake at a time per machine, `<storage>/bake.lock` (`bake_lock()`, `:1076`; `release.sh` takes the same
  lock). The step's process inherits the lock, so it stays held while a step runs even if the runner dies.
- **Try**: `python3 -m bake.step_folders try TAG --work=DIR` runs one step as `release.sh` would, its command taken from
  `release.sh --dry-run`. `try-all --work=DIR [--from=TAG [--cold]] [--to=TAG]` runs the steps in order and stops at the
  first failure.

### Who calls it

- **A release** starts with a read-only check of the found layer and readings' sides. `bake/release.sh --run`
  runs the steps, verifies the result, places it in `data/world` and pushes the world pack.
  `python3 -m bake.bake_inputs commits` lists the files for the landing to commit.
- **A landing** with `tools/land.sh --bake` runs the release after the merge when `python3 -m bake.needs`
  reports a stale world. The flags `--bake-resume`, `--bake-from` and `--bake-manual` control a resume.
- **A deferred bake** leaves a temporary record named `bake_pending.json` in `data/world/`.
  `tools/land.sh --defer-bake` commits the outstanding differences there. The next successful bake landing
  removes the record in the same commit that updates the world.
- **A trial**: `release.sh --run --out=DIR` (no found refresh, no push); `tools/preview_bake.sh` runs it with
  `--no-verify`.
- **Is a bake needed?** `bake/needs.py` compares the world's `manifest.json` with the tree and names the steps each
  difference wakes.

### Where to look when it breaks

| Symptom | Look at |
|---|---|
| a step failed | `<work>/<tag>/step.log`; `release.sh` prints its last 25 lines and the resume command |
| a finished or failed run's logs | `<storage>/bake-logs/<stamp>-<target>/step<TAG>.log` (the newest five runs) |
| "broke its folder rule" | the named file: an undeclared read or write; fix the step or its `Code` row in `bake/recipe.py` |
| a step ran that should not have | the `runs: <why>` line at the top of its log (`why_not()`) |
| what moved in the store | `changes-<label>.json` beside the store (`bake_store_driver end`), the store's journal |
| far tiles redrawn | `python3 -m bake.far.far_levels --plan --in=DIR` (draws nothing, lists the tiles and why) |
| refused before step 1 | `tools/preflight.py` (map lineage, map-bound files), 8f's GPU driver probe, a landing package's slot, a `PF_*` variable set |

## 2. Every step, in release order

Times are a cold step's own run on the test machine, rounded. Most come from the cold `try-all` of 2026-12-12 (3898 s in
all; the table in [the bake pipeline](bake-pipeline.md#the-release-steps-one-by-one-measured-2026-12-12)); the steps 7p to 7k
from the cold proof of their split on 12-13; steps ported off Godot on 12-13 from their workers' notes
(`<storage>/bake-split/workers/*-notes.md`). A Godot step's time includes Godot's start and any slot wait.

"Writes": **E** an end result the game or the release keeps, **I** an intermediate only a later step reads.

| Tag | Name | Engine | Cold | Reads | Writes |
|---|---|---|---|---|---|
| 1m | area masks | Python | 5 s | store `room.pm` | store `area_mask` |
| 1r | relief reading | Python | 3 s | store `area_mask`, `data/world/relief.json` | store `relief` |
| 2 | reading facts | Python | 14 s | store `room.pm`, `reading` | store `fact` |
| 2p | people | Python | 6 s | store `room.rr`, `entry` | `people.json`/`.var` **E**; store `people` |
| props | props decisions | Python | 22-26 s | store `room.rr`, `reading`, `entry`, `people` | store `props_room`, `props_room_why`, `props_report` |
| 3l | rooms layout, no land | Python (`bake/layout_py`) | about 60 s | store room, exit, cell, entry, people, props | `front_stairs.json`/`.var` **E**; store `layout_*` (6 kinds) |
| 1t | terrain facts | Python | 2.4 s (95 s as Godot) | store `area_mask`, `layout_elevation`; the facts hand file | store `terrain_fact`, `terrain_fact_area` |
| 3 | edges | Python | 813 s | store room, exit, cell, entry, people, `layout_room`, `layout_space`, props | 14 store kinds |
| 3r | rooms | Python, forked | 45-53 s | store room, exit, cell, entry, people, `layout_room`, `layout_space`, props | `rooms.json.gz`/`.var` **E**; store `room_fact`, `room_fact_reads` |
| 3y | verify of the doors | Python | not timed | store `edge`, `door`, `edge_land` | verdict pieces |
| 5 | the land | Python, forked tiles | 745 s | store `heights_*`, `fact`, settle, census, `layout_room`, `room`, `people`, `layout_stair`, edge kinds | the 40 land files **E** (`recipe.LAND_FILES`); store `land_surface.land`, `side_ground`, `room_floor`, `coarse_mark`, `world_meta.world`, `surface_doc.world`, `surface_inputs.world`, `hand_receipts.world`, land kinds, resume |
| 6e | edges on the land | Python (`bake/layout_py`) | ~150 s | store `land_surface.land`, edge kinds, the land's cells and banks, props, `people`, `layout_stair` | store `land_answer`, `land_asked`, `side_way` |
| 6c | cave shell members | Python | 8 s | store answered edge kinds | store `shell_room`, `shell_frame` |
| 6w | ways on the land | Python (`bake/layout_py`) | ~75 s, every room decided (author's measurement outside a bake, 2 workers) | store `land_surface.land`, `land_answer`, rooms, `shell_room`, `shell_frame`, props, `people`, `layout_stair` | store `land.baked_*`, `way_end` |
| 7 | answered edges, side plan | Python | 68 s | store edge kinds, `land_answer`, `side_ground`, `coarse_mark` | `edges.json.gz`/`.var`, `sides.json` **E**; store `world_edges.world` |
| 7p | paint | Python | 29 s | 5's files; store `world_meta.world`, surface inputs, constraints, `side_row`, `exit_door` | `paint.bin`, `paint_ways.bin`, `corridors.bin` **E**; paint tiles, `paint.secret` |
| 7v | ring gates | Python | 1 s | store `surface_doc.world`, sides | store `way_gate` |
| 7c | cover and ground field | Python | 55 s | 5's files; store `world_meta.world`, paint entry, cover tiles, `props_room` | `cover.bin`/`.json`, `ground_field.bin`, final `world.json`/`.var` **E** |
| 7y | verify of the land | Python | 53 s | 5's, 7's, 7p's and 7c's files; the hand's places and side lines | verdict pieces |
| 7s | side pieces | Python | 99 s | 5's files, 7's `sides.json`; store `world_meta.world`, `world_edges.world`, `land.baked_ground`, shell, receipt book, side keys | `side_pieces.bin`, `side_ways.json.gz`, `frame_land.bin` **E**; side kinds, `way_wall`, the receipt book for 8w |
| 7sy | verify of the sides | Python | not timed | 7s's files, 5's and 7c's land, 7's edges | verdict pieces |
| 7k | cave shell, play zones | Python, forked | 270 s (30 s replay) | store `world_edges.world`, way ends, sides, gates, walls | `cave_shell.bin`, `play_zones*.json`, `play_zones.var` **E**; shell way kinds |
| 7ky | verify of the caves | Python | not timed | `cave_shell.bin`, `edges.json.gz` | verdict pieces |
| 8s | ways seated | Python (`bake/layout_py`) | ~75 s, every room decided (author's measurement outside a bake, 2 workers) | the final world files; store `land_answer`, `people`, `layout_stair`, rooms, shell, props, `way_end`, `way_shell_seat` | store `seat.baked_*`, `way_ground_seat`, `way_height` |
| 8w | way records | Python | 6-10 s | store way kinds, `room_fact`, seat layout, `door`, `edge`, `props_room`, `heights_report`, 7s's receipt book, the surface piece | `ways.json.gz`/`.var`, `hand_receipts.json` **E** |
| 8 | found land, layout | Python (`bake/layout_py`) | ~125 s | every world file but 7k's and `ground.bin`, 8w, 2p/3l files; props, `shell_room` | `overlay.var` **E**; store `baked_layout`, `baked_ground`, `baked_room`, `baked_space` |
| 8p | people's floor | Python | 90 s on a loaded machine | store `land_surface.land`, `room_fact`, `room.pm`, `entry`, baked layout and ground; the layout and play zone hand files; `play_zones.json` | `people_floors.json`/`.var` **E** |
| 8o | ground owners | Python | 5 s | world files; store `world_edges.world`, baked layout | `ground_owners.json.gz` **E** |
| 8i | land inputs | Python | 10-13 s | world files; store baked layout | `land_inputs.bin` **E**; store tiles |
| 8x | layout export | Python | 8-10 s | store baked layout | `layout.var`, `room_rows.bin` **E**; store `baked_export` |
| 8y | verify of the pieces | Python | not timed | 3r's rooms, 8w's and 8x's files, 5's, 7's, 7c's and 7k's; store baked layout, `baked_export` | verdict pieces |
| 8g | far rasters | Godot (`bake/steps/far_rasters.gd`) | 4 s; 170 s with a cold Godot start | world files; store baked layout | store `far_rasters.layer`, `.meta` |
| 8f | far levels | Python + Godot (`bake/steps/far_tiles.gd`) | 368-1055 s | world files; store layout, land tiles, paint tiles, rasters | `far_levels.0-3.bin` **E**; tile kinds, `land_drawn` kinds |
| 8n | place pictures | Python | not timed | store `land_drawn` kinds, paint tiles, `paint.secret`, land tiles, rasters, layout | `land_place.N.bin` **E**; store `land_place.tile` |
| 8t | room tiles produced | Godot shards (`bake/room_tiles/produce.gd`) | 177 s | world files, 8's `overlay.var` (the props in it), 8x, 3r, 8w, features; 7s's side tile pieces in the store (the closing pieces props keep clear of; every run reads them all: decoding 6528 takes 0.4 s, FIX.1456) | store `room_tiles.in`, `.ground`, `.trees`, `.floor_numbers`, `.file`, `.held` |
| 8tp | room tiles packed | Python | 38 s | store room tile kinds | store `room_tiles.tile`, `.tile_of` |
| 8te | room tiles export | Python | 1 s | store room tile kinds | `room_tiles.bin` **E** |
| 8r | wall facts | Godot (`bake/wall_facts/produce.gd`) | 46 s, 24 s of it the rooms (by hand, outside a bake) | world files (the land, 7's `edges.var`, 7s's `side_pieces.bin` and `frame_land.bin`), 3r, 8's `overlay.var`, 8w, 8x | `wall_facts.bin` **E** |
| 8u | floor pictures | Python, Mesa software renderer | not timed | store `room_tiles.floor_numbers`, its GLSL, `data/render/floor_tiles.json` | store `floor_picture` |
| 8ue | floor pictures export | Python | not timed | store `floor_picture` | `floor_pictures.bin` **E** |
| 8m | room table | Python | 4 s | the map seed | `map.var` **E** |
| 9 | manifest | Python | 7 s | every release file | `manifest.json` **E** |
| 10 | verify | Python | 18 s | every release file, 9; store every earlier verdict, edges, layout, far tiles | `verified.json` **E**; verdict pieces |
| 11 | place | Python | small | every release file, 9, 10 | `data/world/` |
| 12 | store push | shell | ~34 s (12-04) | `data/world/` | the store's world pack |

The game uses `room_tiles.bin` as baked, in development builds as in exported ones: the bake's keys own its staleness (8t reruns
when its code stamp changes). Its stamp rows (RTL1, 32 bytes each; the found layer by its view sum) name what it was made from; the
runtime checks only the rooms.var input digest for preloading and leaves code validation to the bake. After editing the room producer's code, rebake (8t) to see the change in baked rooms (2026-12-14,
Bake reshaping's decision for the user to confirm).

In numbers: 48 release steps; 4 start Godot: 8g, 8f and 8r by decision ([the rules of the bake](../contracts/bake-rules.md), 1.6), 8t
until it is Python (FEAT.586). 1 and 1s are authoring tools outside the release (ADR 0352); 11 and 12 are outside the folder rule.

## 3. The steps

Each section: what it does; what it reads and why; what it writes and who reads it; the hard part; how it redoes an edit;
traps; tickets.

### Before the steps: the bake's begin

`python3 -m bake.bake_store_driver begin` (`bake/bake_store_driver.py`) runs the one ingest of the map, the overlays and the
readings into the store (kinds `room`, `room.pm`, `room.rr`, `exit`, `cell`, `entry`, `reading`) and notes the start seq. A step that
needs of the map only which id a room key names (5, 6e, 6c, 6w, 7, 8s, 8) asks the `room` pieces (`bake/shared/room_ids.py`), not the map.
That is why `release.sh` passes `--no-ingest` to steps 2, 2p, props, 3l, 3 and 3r: they read the ingested pieces and put
none. A transformer run by hand without `--no-ingest` ingests again: correct, but it moves seqs.

### Before the release

The former steps 1 and 1s are authoring tools (ADR 0352). The designated writer uses `tools/found_refresh.sh`
to update `data/overlays/found.json`. The readings tool writes the blocked sides in `data/overlays/readings_sides.json`.
Both layers are committed inputs. A release or trial runs `python3 -m bake.layout_py.found_fresh` before ingest
and stops if either layer is stale. Step 8 still decides placements that depend on the baked land.

### 1m: the area masks

- **Does**: resolves every area of `data/world/pandora_areas.json` into its rooms on MMapper's graph: anchors, ways in, a
  traversal with stop rules and a hand list (`bake/inputs/area_masks.py`). No Pandora map is read.
- **Reads**: `room.pm` pieces (the graph), the areas file, `data/vocab/directions.json`.
- **Writes**: one `area_mask` piece per area (mask, border, entries, problems), read by 1r, 1t and 5h.
- **Hard part**: an area must be defined on the graph alone and stay stable under map edits. A non-draft area whose mask is
  empty, names a missing room or misses a check room fails the step.
- **Redo**: all 20 areas each run, 1 s, put read-on-write. An area is a walk along the map's exits from its anchor rooms. Only a
  change at a room the walk reached or at one beside it can change an area. The step keeps no list of these rooms, so it walks
  all 20 areas again (rule 3.1, PERF.79).
- **Tickets**: FEAT.607.

### 1r: the relief reading

- **Does**: takes the committed relief reading (`data/world/relief.json`) and puts it into the store
  (`tools/relief_read.py --restamp`, `bake/land/relief.py put_reading()`). Nothing is read again.
- **Why**: the Misty block's height prior is the relief reading. It is checked by its rooms, not by a map hash (FIX.937 F3):
  `relief_problem()` refuses it when a room it read (its area's rooms and its ring) is not on this map, or stands on another
  cell, or has another name or terrain than the one it read. A room moved outside the reading does not stale it. The store
  keeps no map digest of it. The cell is MMapper's own on both sides (`knowledge.map_cell()`): a reading made with
  `--spaces` reads its moved rooms at the client's cell (`at`) and writes MMapper's beside it (`mmapper`), and the bake's
  moved rooms keep theirs as `mmapper`, so step 1r, preflight and the bake hold it to one rule.
- **Writes**: `relief` pieces, read by 5h.
- **Trap**: the reading itself is made outside the bake, by hand runs of `tools/relief_read.py` (3,184 lines). The release
  only checks and stores it.

### 2: the reading facts

- **Does**: turns each room's words ("the path rises north", "a peak") into small height facts
  (`bake/facts/transform_facts.py`; the rules are `bake/facts/terrain_facts.py reading_facts()`).
- **Reads**: `room.pm`, `reading`; the vocab tables and `bake.json` (in the step's code key).
- **Writes**: `fact` pieces, read by 5h and by the room planes of 5.
- **Redo**: per room (`bake/facts/reading_queue.py`). A changed reading wakes its room. A changed map room wakes itself, the
  rooms with an exit into it and the rooms near enough to name it. Skipped when nothing it reads moved. Changed code or a
  changed table (the word lists, `bake.json`) makes every room again, 10 s.

### 2p: people

- **Does**: which people built each room (`bake/people/transform_people.py`, rules `bake/inputs/folk.py`; ADR 0231).
- **Reads**: `room.rr`, `entry` (the overlays' per-room sections, regions, cultures, sizes).
- **Writes**: `people.json`/`.var` (the game reads it) and `people` pieces. Every downstream step (props, 3l, 3, 3r, 5, 6e, 6w, 7, 8s, 8) reads the pieces (`bake/people/people_pieces.py`).
- **Redo**: per room: a changed room or per-room entry wakes that room; any other changed entry wakes every room.

### props: which props every room gets

- **Does**: decides every room's props from its reading, the registry, the word rules (a Python port of `RoomProps.derive()`),
  the flag sets and the hand layers (`bake/props/transform_props.py`).
- **Reads**: `room.rr`, `reading`, `entry`, `people`; the props data files named in `bake/folders.json` row `props`.
- **Writes**: `props_room` (what the overlay holds), `props_room_why` (why), one `props_report`. No file: step 8 merges the
  pieces into the game's `overlay.var`.
- **Hard part**: every reader of `props_room` is a Python step; the Godot steps (8g, 8f, 8t) read no props pieces.
- **Redo**: per room (`bake/props/prop_queue.py`). A changed reading, people or hand entry wakes its room and the rooms that see
  it, a changed region entry the rooms of that region. A change in the map's room records (`room.rr`), in a table it reads (the
  registry, the prop rules, the word lists) or in the code makes every room again, 25 s.
- **Traps**: the tag has no number; it runs between 2p and 3l. Seven later steps read the props pieces (3l, 3, 3r, 6e, 6w, 8s, 8); 8t reads them inside 8's `overlay.var`.
- **Tickets**: FEAT.606.

### 3l: the rooms layout, no land

- **Does**: lays the whole map out as the game's layout does (no land), in Python (`bake/layout_rooms/transform_layout_rooms.py`
  over `bake/layout_py`, a port of `LayoutPipeline`), and puts what the room rules read: `layout_room` (frame, cell, centre,
  size, storey...), `layout_space`, `layout_stair` (exported as `front_stairs.json`), `layout_storey`, `layout_land`,
  `layout_elevation`.
- **Reads**: room, exit, cell, entry, people and props pieces; the shipped overlay layers, found.json.
- **Writes**: read by 1t, 3, 3r, 5, 6e, 6w, 7, 8s and 8 through the store (`layout_room`, `layout_space`, `layout_stair` via `bake/layout_rooms/stair_pieces.py`); `front_stairs.json`/`.var` exported for the game release.
- **Hard part**: the layout is the largest body of game code the bake depends on (frames, spaces, storeys, settle, front
  stairs). The port reproduces Godot's float32 maths (`bake/shared/vec32.py`), its sort (`godot_math.GodotSort`) and its JSON
  float printing; it was proved equal to Godot at every layer boundary (B3-B10) and on the whole output. It reads every
  layer and stops on the first entry the game would refuse (`bake/layout_py/overlay_check.py`, OverlaySchema's checks). A
  room's look fields (path course, boundaries, props) come through its terrain, region and own patch, one resolver
  (`room_facts/overlay.py` Inheritance) for the bridges, the decks and the paths.
- **Redo**: lays out the whole map each time an input moved, 50 s, because the code works out all places in one go. No reason
  in the answer is known, so this breaks rule 3.2 (PERF.79). A hand move inside one closed portal still loads and places the
  map, but puts only that portal's rooms and the rooms joined to them. The pieces are put read-on-write, so only moved rooms
  wake 3 and 3r. Skipped when nothing moved.
- **Traps**: raise `SCHEMA` when the emit changes: 1t refuses an older schema. The game keeps its own GDScript layout (it
  runs it live); the Godot smoke tests guard that the two agree.
- **Tickets**: FEAT.599.

### 1t: the terrain facts

- **Does**: the knowledge layer's height facts per area (`bake/facts/terrain_facts.py --all`): words in room descriptions
  (`rise`, `peak`, `valley`, `river`, `storey`), the layout's elevation records, the hand file `terrain_facts_hand.json`.
- **Reads**: `area_mask`, `layout_elevation`; the facts hand file.
- **Writes**: `terrain_fact`, `terrain_fact_area`, read by 5h.
- **Redo**: all 20 areas each run, 2 s. An area's facts come from all its rooms.
- **Trap**: it runs after 3l because it reads `layout_elevation`; it was a Godot step until 12-13.
- **Tickets**: FEAT.598.

### 3: the edges

- **Does**: decides every side of every room once: closed, open, opening, door, way up or down, its wall kit and door model
  (`bake/edges/transform_edges.py`; per room `bake/edges/per_room.py:392`). A side whose answer depends on the land (a
  river's bank, a shore) is listed under every possible answer (`land_if`). Step 6e answers it later. Within one edge,
  answer sets that agree on every question a calculation asked give the same record and side row. Step 3 reuses that
  calculation inside the edge's one set of reads and copies both results so each alternative can change independently.
  A new question restarts the search, including the check against the original edge without land. Two faces of one way carry
  their window in one place (`bake/edges/way_sides.py`): the middle of the stretch two touching rooms share, else (across a
  gap or apart) the middle of the room's own side.
- **Reads**: room, exit, cell, entry, people, `layout_room`, `layout_space`, props; the data files of row `edges`.
- **Writes**: `edges.json.gz`/`.var` (read by 5) and 14 kinds (`edge`, `door`, `exit_door`, `side_row`, `frame`,
  `edge_land`, `edge_room`, `edge_reads`...), read by 6e and through it by everything after.
- **Hard part**: one answer per side that the land, the side pieces, the cave shell and the game all agree on, with no land
  read (FEAT.517: the map is reproducible). The checks stop the step with nothing put: a face in two records, a side in
  none, any check of `bake/edges/checks.py`.
- **Redo**: per change: each record keeps the reads it made; a changed room, cell or space wakes the records that read it.
  A new store, a code change or a layer section no room owns runs the whole map. Cold, it is the longest Python step.
- **Trap**: the `RETIRED` kinds (front stairs, ranks, views) are read and removed by each run; front stairs moved to 3l.
- **Tickets**: FEAT.516, FEAT.517, PERF.110 (cold time), FEAT.586 (the stages read pieces, not the file).

### 3r: the rooms

- **Does**: every room's facts the game reads (sky, ground, walls, ways...), decided in Python
  (`bake/rooms/transform_rooms.py`; rules in `bake/room_rules/room_facts/`).
- **Reads**: room, exit, cell, entry, people, `layout_room`, `layout_space`, props, step 3's `side_row` (which ways are framed).
- **Writes**: `rooms.json.gz`/`.var` (the game reads it; 6e, 6w, 8s, 8 and 8t read the file), `room_fact` (read by 4) and
  `room_fact_reads` (each room's reads).
- **Redo**: per room: a room wakes when anything in its `room_fact_reads` changed, when a room it leads to or from changed,
  or when a section no room owns changed (`wakes()`, `:45`). Woken rooms run in chunks on the fork pool.

### 5h: the heights of the rooms and the coarse land

One run of `bake/land/heights_step.py` (`recipe.heights_command()`, for the release and both baselines). Three passes, each read, fit, solve
and land: two trials, then the real one, because rivers and decks move floors after the solve. A trial ends at its rooms' floors, stamped by
the function step 5 stamps with; what the land did to them is what the next pass allows for.

- **Does**: lays Arda's heightmap under MUME's rooms, bent to MMapper's cells (`fit_warp`, `bake/land/warp.py`); solves
  one floor height per land room from the prior, the exits and the facts (`room_heights`, `bake/land/room_heights.py`)
  with the story's ups, downs and storeys (`story_enforce`, `bake/land/story.py`); makes the coarse land (2 texels a cell).
- **Reads**: the map, Arda, `bake.json`, `found.json`'s `bake` section, the hand layers and the readings that move a height (`recipe.HEIGHTS_SOURCES` names the
  room layers), masks, facts, relief and the settle input's pieces. `tests/test_heights_wakes.py` runs the step on the made-up map and holds what wakes it.
- **Writes**: `heights_*` (`bake/land/heights_pieces.py`): a room, a row of the story, a pair of a channel, a course of the hand's rivers, a line of the
  report, a block of 128 cells of a grid. Nobody but step 5 reads them, and step 5 stops with the name of a part it asks for and `5h` does
  not hand on. `ground.bin`, a picture for tools. For its own next run: the windows and the areas of each pass.
- **Redo**: the shifts of the trial passes are read back from the story cache (`bake/shared/story_cache.py`). The heights are solved in windows
  (`bake/land/solve_regions.py`), three passes: every window prepares its problem from this bake's inputs, and is solved again only where a
  value of the problem, the code that ran inside its solve, or a file that solve used (word lists and `bake.json`) moved
  (`bake/land/window_pieces.py`). Each pass checks its own complete window first. A trial worker that runs `room_heights` keeps a copy
  of all four results before the story adjusts them and sends it to the parent. Later misses for that block can use a fresh copy if only the
  floor shifts differ and the code and files of the initial solve still match. The worker passes those dependencies on and runs the
  whole adjustment with the new shifts. The final pass discards the copies. Each pass lays its own coarse land.
  The log counts complete windows read back and initial solves reused separately, and names what changed for each solved window.
- **What wakes step 5 after it**: a height, a row or a line of the report that moved. A run of `5h` that moves none leaves step 5 asleep.

### 5: the land

One run of `bake/world_bake.py` (tier `release-land`, `--tile-pieces`). Its stages
(`STAGES`): read, fit, heights, fine field, write, planes. Details: [the bake pipeline](bake-pipeline.md#the-stages).

- **Does**: takes the heights and the coarse land of `5h`, then makes the fine
  grid (8 points a cell, about 52 million points): rooms stamped, the surface solved per tile with overlaps
  (`bake/surface/surface_bake.py:702`), rivers and lakes, crags and blades; then the planes and faces stage solves the land
  again tile by tile to match the words (cliffs, banks, beds, cave mouths), in a fresh process
  (`tools/planes_faces_stage.py`; tiles in colour order, `tiles_side_by_side`, `:109`).
- **Reads**: the map, Arda, `bake.json`, `found.json`'s `bake` section, the hand layers, 3's edges; the store's people
  and front stairs (`people`, `layout_stair`), reading facts, settle, census and `layout_room`; the heights as `heights_*`, so no mask, terrain fact or relief.
- **Writes**: the land files (`recipe.LAND_FILES`), the release's own: no later step writes one of them again; land kinds (land blocks,
  surface tiles, planes tiles, `land_cells.land`, `side_bank.land`...); the stamped grid and the solved surface for its own next run
  (`land_keep.*`, `bake/shared/surface_resume.py`), with what the word cliffs, the join and the face kinds left. Read by every step after it.
- **Hands over** at its end (`world_bake.hand_over()`): the land's rasters and tables for the layout (`land_surface.land`), the surface's
  inputs for 7p, `world.json` and `surface.json` for the paint, the cover and the sides (`world_meta.world`, `surface_doc.world`), the
  story's receipt book for 7s. Each room's ground and the coarse marks for 7's side plan (`side_ground`, `coarse_mark`) are put earlier, before its own.
- **Hard part**: the planes tiles depend on their neighbours, so they run nearly as a chain; the whole must be
  byte-reproducible for any worker count (fixed tile order, solved in float64 and rounded to float16 once, `PYTHONHASHSEED=0`).
- **Laid ground**: a patch of `ground_patches` in `data/overlays/land_hand.json` (GP.n) keeps the heights and the water of a trial a
  person is steering. `bake/planes/laid_ground.py` holds its points as a canyon's walls are held, in the tiles and through the join. A room of water
  in a patch takes its level from `heights_hand.json`; a dry room's stand there shrinks to the points the patch
  does not hold, and a bridge, a gem's bed and the core of a front stair keep their own plates. A gem's bed that stands on a
  patch needs room to its neighbour's: where the drop to the next bed is steeper than `socket_fit.CUT_GRADE`, its rim is cut as a cliff.
  A doorway's threshold and a waymark's pad on a patch are laid after it and win: the patch must already lie as they leave it
  (`tests/test_laid_ground.py` Doorways runs both over every patch before a bake).
- **Peaks**: the land without a room round a room named as a peak is let down below that room, first on the coarse land (5h, about 1 s),
  then on the mountain's crags (5, about 1 s on every run, over the whole mid grid because a cut crosses the blocks); at most 12 units
  together (`bake/shared/summit_land.py`, MAPEDIT.1159).
- **Redo**: every stage runs; inside, surface, mountain, planes and paint tiles are read back where their input hash is
  unchanged. A pass over the whole map (the stamp, the solved surface, the room planes, the word cliffs, the join, the face kinds) is read back
  while everything it reads is the same, else it runs whole. A result kept so names the files its own making read, not what the step had opened before.
- **The coarse bodies are planned beside the stamp** (`world_bake.coarse_beside()`, `beside.Beside`): the stamp is handed no ridge
  (`fine_stage.stamp_view()`, which is also all its key holds of the settings), and the surface waits for the plan.
- **The room planes stand on the surface's constraints** (`constraint_pieces.handed()`, `taken()`): the surface sums what the plane solve reads of them
  when they are built, the planes' process takes them over a file and builds them again only where a sum moved. The kept solve is keyed by that sum.
- **Its own side plan is a question** (`world_bake.ask_land_sides()`): a process of its own (`bake/side_pieces/land_sides.py`) composes it and writes
  what the land takes of it (`side_land.taken_of()`: which sides are secret, on a plate, or have an entrance and where). The plan's code is not
  step 5's code. When that code changed, the runner asks again before it wakes the step (`bake/step_asks.py`); the same answer leaves the land asleep (BAKE.170).
  It reads the store and committed files alone, so it runs beside the write stage, the sites and the room floors (`beside.Beside`); the
  planes stage waits for it before its own process, whose kept passes are keyed by what stands in the folder.
- **What the stamp and the surface keep for the next bake is written beside the step** (`surface_resume.kept_beside()`): the stamp while the surface
  is solved, the surface's pieces and its state once the side plan's ground is put, for the store takes one writer at a time. The planes wait for
  both. A write that fails fails the step; a step that fails otherwise ends them first; one killed midway leaves the store as it was.
- **The tiles of the planes stage**: what one reads, what its kept result holds and when it is read back: [below](#the-tiles-of-the-planes-stage).
- **Traps**: it lays the land by the edge table before the land's answers and by its own side plan. Both leave its folder:
  the release's are 7's, with the answers. `world.json` leaves too (7c writes the final pair), and `corridors.bin` (7p writes it).

#### The tiles of the planes stage

The land is solved again in tiles of 16 cells (`TILE_CELLS`), in nine colours. A fine point is an eighth of a cell.

**The land is a fold.** For every point: the surface's land, then the results of the tiles whose window (3 cells round the tile) holds the point, in the
order of their colours. Nothing else goes in. Two tiles whose results meet are always `near()`, so their order is fixed.

**What a solve reads of it.** Heights and water in its window and 13 points round it (`planes_keep.seen_window()`; another point raises, `SeenLand`),
and for each room of water in its window whether the reach that names it is a river. All else it reads is an input with a row in `TILE_READS`.

**The hand's land** (`data/overlays/land_hand.json`) reaches a tile by value, never as a file. Walks, ridges and lakes are rows of the inputs and wake the
tiles whose rooms they name (`ROOMS_IN`). A summit wakes the tiles whose piece of the mountains' field it moves (`in.mountain`, a `GRID`); a read of the
field outside the points the key covers raises (`SeenMountain`). So one changed line makes the tiles it reaches again, and a changed reason or date none.

**Window constraints.** Direct and ahead builds use the same surface builder. Both use the room cuts to make portal faces, door areas and
entrance reports, and keep the ridge areas. Only the surface solve needs the tension grid, cut coverage, joins, ridge lips and cut index.
When tiles need solving, the stage reads the surface owner's plates, corridors and room cuts in one snapshot and closes the reader before
forking. The owner's code and tables must still be current. Every window checks each object's stamp against its own inputs and computes misses.
The snapshot stays out of the window sent to a tile and out of the tile's key.

**Laid where it is solved** (`bake/planes/tile_laying.py`). Heights, cuts, classes, rock and paint lie in memory that all tile processes share (about 180 MB,
once). A tile's process solves it, works out its window on copies, tries its record on the documents, writes its window into the shared grids last
and hands its pieces back. So a failed tile leaves no trace; a process that dies before the stage has its pieces stops the stage. The memory has no name: it goes
with the last process, and the tile processes die with the stage. All that a laying reads or writes lies in the tile's window, 24 points round it. A solve reads
37. Tiles that are not `near()` stand 160 points apart, so no two of them ever meet. A tile starts when its earlier neighbours are laid. The stage's own process hands out work,
pastes kept blocks and takes records (`TilesRun` in `planes_faces_stage.py`).

**Two pieces a tile.** The keys are asked when its earlier neighbours are laid or pasted, so they name the land itself and no list of effects:

| piece | what it holds | read back while |
|---|---|---|
| `planes.land.tile`, the result | what the laying, the massifs and cliffs, the side census and the join read of the solve; no clock and no set | the tile's own inputs stand, and `seen` stands |
| `planes.land.block`, the laid land | its window of every grid as it leaves it, its water runs, its record for the documents, its key | its key stands (`Land.key()`) |

| key part | what it names |
|---|---|
| the tile's own inputs (`planes.land.tile_in`, `.room`, `.ctx`) | every row of `TILE_READS`: by room, cell, window or whole; the surface's heights and water within 10 cells (`READ_CELLS`). Known before any tile runs, so the windows are made ahead |
| `seen` | the heights and the water a solve may read (`seen_window()`), as the earlier neighbours left them, and the rooms of its window that they gave to a river or took from one |
| the block's key | the result; the window's heights, water, sea, open sides and paint, and its own cells' water class and far rivers, as they stand before it is laid; the grids' frame |

Both pieces belong to the step `planes.land`: a changed code file or table that ran in a solve or a laying makes all of them new.

| what happened | answer |
|---|---|
| nothing changed | nothing is solved and nothing is laid: every block is pasted, no tile process starts |
| a neighbour changed where the tile does not look | its result stands, its block is pasted |
| a grid moved that no solve reads (paint, water class) | the tile is laid again, not solved |
| a neighbour failed | the tile sees the land that stood there, and is solved again if that is another one |
| a tile vanished, a new one, another colour order | the list of the tiles is an input of every tile: all are solved |

**Rim sides.** Where a hand closes a side on a drop's edge, by a line of `sides_hand.json` or by a room's `boundaries` in `layout_hand.json`
(rock, hedge, stone; a line speaks first; `side_hand.rim_sides()`), the solve holds the room's points from its middle to that side's line at its plane, and with no room across the second and third points past the line at the land's own lower level
(`bake/planes/rim_level.py`, FIX.1455). Each tile records the held points of its own cells and their heights; the stage writes them to
`planes_faces.json` `rim_level`, and the verify judges those points alone.

A bed that would stand as a needle settles against the ring round it (`bake/shared/land_mask.py`), and such a change could run from point to point. No distance has to be
trusted for that: `seen` holds the points themselves.

**The documents are folded once** (`bake/planes/tile_documents.py`), after the last tile, from the surface's `water.json`, `heights.json` and `surface.json`, record by record in the
tiles' order: ids, the order of lists and keys, and a room that two tiles write come out of that order alone. Then the files are written. A record is made of
the result alone; what hangs on the documents (the letter a side has, whether a room has a plate) is decided in the fold.

**The stage's own work** for all tiles: reading the grids, the keys, pasting, the fold, writing the files, and unpacking every result for the massifs, the cliffs and the census. It is
for the whole map each run; the log has a line for each part. The word cliffs, the join and the face kinds are kept as one result each
(`stage_folder.kept_pass()`, `land_keep.word_cliffs`, `.join`, `.face_kinds`): the key names the files of the stage's folder as the pass finds them, its
other values and the knobs, and what it left there is read back while they and the files its making read stand. They read the whole map, so they
have no pieces: land that moved anywhere runs them again. To see what a tile did step by step: `tools/planes_tile_replay.py`.

### 6e: the edges on the land

- **Does**: answers the edge table's land questions with this bake's land (`bake/edge_land/transform_edge_land.py`):
  banks, land and sea from the `side_bank` and `land_cells` pieces; rock faces by the Python layout on `land_surface.land`
  (`bake/layout_py`, `MapPresentation.raised_face`), asked when the code, face questions or land moved
  (`faces_key()`, `:70`, guarded by `Dirty`).
- **Writes**: `land_answer`, `land_asked` (read by 6c and 7 with the edge table, `answered_edges.load_answered()`; 6w and 8s read the answers
  alone; no `edges_land.json.gz`);
  `side_way`, every way through a side: the edge's side row, or the row of the alternative the answers pick, without its prose
  (`side_way_pieces.py`; read by 7v, 7k and 8w).
- **Redo**: a changed edge, side row or alternative that asks the land nothing new is checked alone, without the map, the land or the
  other edges (`reuse()`); everything else runs the whole step. Only a row that differs moves its piece.
- **Trap**: the land was laid before the answers: 5's own coarse bodies and side plan do not see the banks and shores 7's do.
- **Tickets**: FEAT.601 (faces from the Python land-mode layout).

### 6c: the cave shell's members

- **Does**: which rooms the cave shell draws and which frames it bakes, in wave order (`bake/cave_shell/shell_members.py`).
- **Writes**: `shell_room`, `shell_frame`, read by 6w, 7s, 8s and 8.
- **Redo**: the whole map, 16 s. A changed edge or frame wakes it only at a cave frame (`reads_change()`); a changed door, side row
  or land answer always does. The answer needs only the frames and the edges that touch a cave room (about 5 MB). It reads the
  whole edge table (293 MB), which breaks rule 3.2 (PERF.79).

### 6w: the ways on the land

- **Does**: Python (`bake/layout_py` via `bake/layout_rooms/transform_layout_rooms.py`) lays the map out on step 5's land,
  puts it as `land.baked_*` pieces and decides every room's way ends (`bake/ways/land_ways.py`).
  A room whose drawn floor is the land itself has no land heights (`ed`) in its ground piece here and in 8s: the way rules ask the land
  (`Grounds.way_record()`), and `LandLayout.edge()` stops the step if one asks for them. The game's copy, step 8's, keeps them.
  The rooms of the cave shells come from 6c's pieces, as in 8s: such a room keeps its floor level to its sides and the room beside it
  climbs or falls to that floor, so the relief kept here is the one the game draws.
  A stair to the room beside, through a doorway in the wall they share, begins in that doorway and climbs under the upper room, with
  a door or without (`ground_plan.behind_side()`); without a door it keeps its place where the lower floor already rises to the upper one.
- **Writes**: `way_end`, `way_reads`, read by 7k, 8s and 8w; `land.baked_ground`, whose relief 7s reads.
- **Redo**: per room from `way_reads`; the layout runs whole in Python each time (about 30 s). A changed edge, door or side row does not
  wake it: of the edges it reads the land's answers alone (`BASE_INPUTS`). Nor does a change of a room's hand line in `door_leaves`,
  `door_sizes`, `doorway_kits` or `one_sided_doors` wake it or 8s (`input_view.reads_way()`): both layouts load the layers without these
  fields (`overlay_defaults.EDGE_ONLY_FIELDS`, `land_input.MODES`). A change in the code the step ran decides every room again, on
  the bake's pool (`way_trace.decided_on_pool()`, pool `way_ends`): all rooms are still decided, only faster (about 150 s for 6w and 8s together,
  measured by the author outside a bake with 2 workers, not in a bake). No change narrows to the rooms that ran the changed code. `land_layout.py` is in the code records of 3l,
  6e, 6w, 8 and 8s, so a change to it wakes all five. The land under all the points the rooms read is sampled at once and once
  (`LandLayout.sample()`): one layout stands on one land, and a changed land needs a new `LandLayout`.
- **Tickets**: FEAT.599 (the land-mode layout port), FEAT.586.

### 7: the answered edges and the side plan

`bake/edge_land/answered_sides.py`. It opens no land grid and lays nothing: until BAKE.102 this step laid the whole land a second
time, for the notches under the ledges' lanes (ADR 0523).

- **Does**: loads the edge table with 6e's answers, sets the building fronts (`gem_fronts.apply()`), marks the edges a coarse body
  stands under (5's `coarse_mark`), and composes the side plan on that table (`side_compose.write_plan()`), a room's floor, landform, hill
  and storey read from 5's `side_ground`.
- **Writes**: `edges.json.gz` with its twin and as `world_edges.world` (7s, 7k, 8o, 8i and 8f read the piece), `sides.json`.
- **Redo**: the whole map each time it runs.
- **Traps**: the side plan needs the ridges 5 laid the land by (both read the same desolation record). The kinds that no step writes
  any more, the second pass's and `way_side` (now 6e's `side_way`), are read and removed by each run (`answered_sides.RETIRED`).

### 7p, 7v, 7c, 7y, 7s, 7sy, 7k, 7ky: what stands on the land

Which step writes a world file: `recipe.world_file()` (step 5, or the step `TAIL_FILES` names).

- **7p paint** (`bake/paint/paint_stage.py`): the constraints are made again from the pickled surface inputs, each plate
  moved to where the planes stage left it, the paint made on them; `corridors.bin` gets the final floors. Per paint tile.
  A marked road (or one the site's row says is a road, `road` on its exit) into a site drawn beside its rooms (Bree) runs up to its entrance (`bake/paint/site_roads.py`, from the sockets of `surface.json`);
  world.json `surface.paint.site_roads` lists these roads.
- **7v ring gates** (`bake/ways/gate_pieces.py`): the ways through a gem's ring gate, from the sockets of surface.json's piece `surface_doc.world`.
- **7c cover** (`bake/surface/cover_stage.py`): each open room's ground from its reading, filled from its neighbours and its
  area's vote, spread to cells, voted regionally (FEAT.290); then the ground field per tile (PERF.62), and the final
  `world.json`/`.var`.
  In a shared cell, `surface.cover.plots` records the crop bounds derived from the room cores. Each entry gives the
  absolute east and south cell and its left, top, right and bottom offsets in world units from the northwest corner.
  The ground field and 8f fade to regional growth at the plot edge. The game places planted rows and sheaves inside it.
  Wild growth still spreads across rooms.
  The road into a town, from 7p's `site_roads`, is worn as the most used (`road_surfaces.used_most()`).
- **7y verify of the land** (`bake/tools/verify.py --stage=land`): every check whose files are finished here, so a bad
  land stops the bake before the side pieces, the cave shell, the far levels and the room tiles. It writes verdicts only.
  **7sy** does the same for the sides and **7ky** for the caves, as **3y** does for the edges before step 5 and **8y** for the ways, the
  hand receipts and the layout before the first Godot step.
- **7s side pieces** (`bake/side_pieces/side_pieces.py`): wall modules, rocks and hedges along every composed side, each
  standing on the final land (about 550,000 pieces), the frames' land, the way walls, the hand receipts. Per side key,
  resumable from checkpoints. With every piece read back it still reads the plan, compares every side's view and checks the rules
  on the whole map; the log line `clock side pieces` names the seconds of each part. The storeys of the world that hold rooms
  off the land are laid each run: to compare all they read costs about as much as to lay them (BAKE.240).
  Step 5 and 7s share front selection, requested dimensions and rock doors in
  `bake/planes/front_rules.py`. Step 5 fits the model and terrain in `building_fronts.py`. The sides read the resulting
  footprints from `mouth_seats.json` and the land from step 5, so a change to the fit code alone leaves their code keys intact.
  Beside a front's footprint a cut deeper than one land point (2 units) is at least three points long both ways, else the land
  stays as it was (`building_fronts.without_notches()`), so no narrow notch is left in the slope.
  It also reads `data/props/hand_gatehouse.json`: the gap the ring's wall leaves for a hand-made gatehouse
  (Tharbad's south gate), by the way's edge key; that way gets no kit gate piece and no lintel wall.
  A doorway between two rooms of one frame stands at the height the walk crosses its line, read from the relief in 6w's `land.baked_ground`
  (`walk_line.crossing()`), a room on a town's stated hillside at the slope's own floor there; on the open land, and where the two reliefs do not meet at the line, it stands on the lowest ground of its side. The wall is laid whole under and over every doorway
  (`side_kits.closed_round()`). A way with no doorway piece stays open.
- **7k cave shell** (`bake/cave_shell/step.py --zones`): the caves' meshes per space in forked processes, as a tile store
  (appendix), then the play zones. A frame's header row also says which rooms of other storeys its rooms see through open rock
  (`sights`, fact `cave.sights`), left out where no room does; no other step reads it.
  A door whose leaf is a sliding panel gets its rebate and its square shaft in the two patches of its hidden way, and the way records its leaf
  (`bake/cave_shell/panel.py`, fact `way.panel`); a panel with too little rock round it, or a built bed
  that comes too near its leaf, stops the step.
- **Hard part**: these ran in one process with the land; split, each reads only what it declares, and a stop keeps its
  finished keys (the step-7 stop fix of 12-13).
- **Trap**: `world_bake.py` without `--tile-pieces` still makes the paint, the cover, the sides and the cave shell in its own run (the baseline tiers).

### 8s: the ways seated

- **Does**: the same Python land layout as 6w, now on the final land, the rooms of the cave shells from 6c's pieces
  (`bake/ways/seat_pieces.py`); Python plans the ledges' courses there, seats the ground ways and decides every way's heights.
- **Writes**: `seat.baked_*`, `way_ground_seat`, `way_height`, read by 8w.
- **Redo**: as 6w. Of the ways' layers it reads the ends and the shell's seats alone (`shell_pieces.ends_through()`), so no gate, wall,
  window or side row wakes it.
- **Trap**: `put()` refuses when the ways over the ground differ between the two lands (`bake/ways/seat_pieces.py:23`).

### 8w: the way records

- **Does**: `ways.json.gz`/`.var`, the game's way records, from every way piece laid over each other
  (`bake/ways/way_export.py`). An exporter: it writes and decides nothing.
- **Hand receipts**: takes 7s's receipt book from the store, adds the answer of every way line (`bake/ways/way_receipts.py`, read
  from the finished records) and of every other hand line whose field `ROOM_FIELD_ANSWERS` (`bake/inputs/hand_receipts.py`)
  marks `receipt`, each by the module named there, and writes `hand_receipts.json`, the only step that does. Step 8 does not
  read it: a changed receipt
  does not wake the layout.

### 8: found land and the layout

- **Does**: Python (`bake/layout/transform_layout.py`) on the final world: lays the map
  out once, searching each space's seat beside its front room on the way, with the one
  list of layers that every layout of the bake reads (`bake/shared/overlay_defaults.py`) and puts `baked_layout`,
  `baked_ground`, `baked_room` and `baked_space` pieces, plus `overlay.var` with props merged in. From step 3's `side_row` it
  writes the sides framed ways leave by (`layout/framed_sides`), which the game's walk reads.
  After vertical seating, each `baked_room` holds the four ordered `layout/neighbours` lists from the final
  `LiveLayout` view of `MapLayout.beside` (fact `layout.placement`). The earlier dry layout precedes those moves.
- **Why**: where a space stands beside its front room is searched in the layout, never an input of the next bake (BAKE.16); the search reads cells and claims, no land.
- **Hard part**: the whole map is laid out after any change; `8s` has laid out the same map before (BAKE.119).
- **Tickets**: FEAT.599 (the port), FEAT.586.

### 8p: the floor people stand on

- **Does**: for every outdoor land room, the outline of the ground that people can stand on, reached on foot from the room's
  middle or the hand's standing spot (`bake/people_floor.py`): slope and step limits, water no deeper than people wade
  (`bake/shared/wading.py`), and a margin to the edge of the room of at most 1.0 and at most an eighth of the room's size.
  The ground is measured in map units over the room as the game draws it (the layout's rectangle times its relief scale).
- **Writes**: `people_floors.json`/`.var`, one outline for each room, in the room's own units: 16 across, whatever its size. A
  room with a play zone, a room with a bridge deck, a water room and an indoor room get none; nor does a room whose stand
  point is off the floor, under deep water or too steep (the step prints how many). The game keeps such a room's people in
  today's area.
- **The hand's floors**: a room in `open_floors` of `play_zones_hand.json` gets that row's outline and `"open": true` in place of a
  measured one, indoor rooms too (`bake/open_floors.py`, FEAT.924). The outline is the line a body's centre may reach. `body` is the
  radius in map units it was drawn for, at least 0.6, the largest the game stands there. The step stops, with each row, room and
  reason, when such a room has a play zone or a bridge deck, when its stand point (the hand's player spot, else the middle; a row
  names none) is off the floor, or when the openings of two open floors joined by an exit do not meet in map units. What a row says alone
  (a list or a key nothing reads, an outline that crosses itself, has no area or leaves the room) is refused before the bake too (`tools/input_guards.py`).
- **When**: after 8, which decides where each room is drawn and how large; the land's heights are final since 5. It reads
  pieces alone, so it can run again without the land.

### 8o, 8i, 8x: what the game reads of the layout and the land

- **8o** (`bake/ground_owners/ground_owners.py`): who draws the ground at every point, as condition chains per rect
  (`ground_owners.json.gz`). The whole map after any change, 5 s: one function, one file. No step and no part of the game reads
  the file (rule 1.5, FEAT.586).
- **8i** (`bake/land_inputs/land_inputs.py`): the land's pictures (country, the regions' rock, owned cells, plate cuts, the
  palette) made once, kept per 64-texel tile as pieces, exported as `land_inputs.bin`.
- **8x** writes `layout.var` (binary rows, ADR 0464) and `room_rows.bin` from the baked layout pieces.
  In the layout header, `room_ids` follows the room rank `k` in the same pieces. For room number `r` and side
  `s` (west, north, east, south), `neighbour_starts[4*r+s]` and the next offset delimit a range of room
  numbers in `neighbours`. The two int32 columns take 4 bytes per offset and reference. The packed game
  load checks the exact room order and ranges. An edited layout or a changed room table uses geometry.
  `tools/beside_probe.gd` compares all four lists against geometry for every room and measures the calls.

### 8g and 8f: the far levels

- **8g** (`bake/far/far_rasters.py`, `bake/steps/far_rasters.gd`): runs the game's `GroundRaster` and cover cells once and
  stores the shader-ready rasters as pieces. A shallow's marshiness (`heights.json`) goes in tenths over its kind in the
  grounds raster's alpha (`GroundTable.kind_code`, `GroundRaster.kind_byte`).
- **8f** (`bake/far/far_levels.py`, `bake/steps/far_tiles.gd`): draws the land past the near levels with the game's own land
  shader into BC3 tiles (2, 8 and 32 units a texel), in four parts under 95 MB each (ADR 0312).
- **8f's parts**: the pool (`bake/shared/piece_runner.py`) works out the cover field of every tile to draw, in blocks of
  4,096 points (`cover_field.BLOCK`, which 7c uses too; a point with no cover within `REACH` cells is zeros and takes no
  sum); Godot and the card draw the tiles; the pool compresses and packs them. The parent hands out, collects and writes
  the store. The log gives each part its own seconds and units; only the line of Godot and the card says "drew". A field
  made to compare a tile is the one the tile is drawn with.
- **8f's roads**: a map road is one class texel wide in `classes.bin`, so its share thins between two texels and on coarse
  levels. The land shader (`world_terrain_body.gdshaderinc`, `far_road`) compares a point's share with the highest one
  round it (`far_road_crest`), only where a texel is over `FAR_ROAD_TEXEL`: the line stays whole and narrow on all three
  levels, and the near levels keep their own limits (`near_road`; `tests/test_far_roads.py`, BAKE.186). `ROAD_CREST` in
  `far_levels.py` is that reach in a tile's key.
- **8f's open water**: the alpha of the cover pass is the share of a texel that is open water: the sea, a river, a pool, a
  water room, and a shallow as far as it is not marsh. The atlas draws the rest of a texel's water as marsh. A river's
  room counts more than its share (`RIVER_PULL`), so it stays blue beside a marsh (`tests/test_atlas_wood_cue.py`).
- **8f's reach**: the 18 scripts that `FarTilesReach` (`tests/test_step_folders.py`) names, and no table; one more is red. What
  asks a map's catalogue for its bake lives in `MapBake` (`src/shared/map/map_bake.gd`), which the drawing does not reach.
- **Hard part**: change detection (ADR 0350). A tile is keyed by the exact bytes of every texture it binds, cut to its
  footprint plus the shader's farthest read; the constants at the top of `far_levels.py` follow the shader. A shader edit
  makes every tile cold.
- **Redo**: only tiles whose key changed, or that have no kept draw on this machine's GPU driver. Measured: a one-room edit
  redraws 3 tiles (8g 4 s, 8f 34 s).
- **Traps**: another GPU driver redraws everything rather than mixing (`release.sh` probes the driver before step 1). Godot
  by decision: the game runs the same code live (the owner and the user, 12-13).
- **Tickets**: FEAT.602.

### 8n: the near land as place pictures

- **Does** (`bake/far/land_place.py`, the format in `bake/far/land_place_file.py`, version 4): makes 12 layers for every tile of
  256 units that has land within 16 cells of an outdoor room: shares of 12 materials, water and snow facts, the cliff's tone, shares of 12
  spot kinds with their reach, the ways and the marks, the near tone (one whole picture of 528 half-unit texels a side, the tile with its apron) and the far tone and the cliff (1 unit); all
  three are WebP pictures (the near one at `NEAR_QUALITY` 96, the two coarse ones at `FAR_QUALITY` 100: their lines show the coding most). Beside a tile stand its patches: what the game lays when it shows a secret walk or a
  miniature, and one patch without rooms (owner plane, whole near picture, far tone) for the rooms the player has not met.
- **Secret walks**: 7p paints every tile without them and once more with each (`bake/paint/secret_walks.py`), and keeps the points
  that differ with a rank, so the game can lay any of them in any order. With all laid, the points are those of the paint with every
  walk in. 7p stops without step 3's `side_row` and `exit_door` (in a world bake without release steps too), and 8n without `paint.secret`:
  no paint is made or shipped that nothing has asked for secret ways. 7p also stops where paths have no clear order at a point a path is drawn.
- **Materials and spot kinds**: a tile holds at most 12 of each. It keeps those whose absence would lose the most ground, its own
  and that of its neighbours along their lines, a place a material fills alone counting more than a trace; at the shared texels a tile shows only what its neighbours hold too, so the two agree. The log names the weight left out.
- **Paths outside owned land** are no paint: 8n writes them into the ways from the roads of 8g's fields. Ways are left blank in the cells of water rooms (kinds 4 to 6); way a's red is the width factor of a marked way.
- **Reads** only pieces of the store, no file of another step.
- **Redo**: only tiles whose drawing, paint, walks, miniatures or neighbours' materials changed; the file is written when a tile did.
- **Judged** by step 10 (`land_place` in `STAGES`, `bake/far/land_place_check.py`): the file against the pieces, the ways and the
  walks against the paint, and every line between two tiles, bare and with all patches laid.
- **Tickets**: PERF.216, FIX.1642.

### 8t, 8tp, 8te: the room tiles

- **8t** (`bake/room_tiles/produce.py`): headless Godot shards run the game's own producers (`RoomFloor`, `GroundProducer`,
  `DressingSite`) over the baked world and hand each room's ground and trees back as Variant bytes, in chunks. Only rooms
  whose stamp differs from their `room_tiles.in` piece are produced (`kept_stamps()`).
  `room_tiles.held` keeps the table parts any kept room read, their state and the token that stands in each room's row, and
  the tokens of runs begun and not finished. A room is kept only when its token's tables are the tables now; a run
  that keeps rooms adds to the list of parts and never shortens it.
  A table edited while a run goes on, even put back before it ends, never makes a token valid again: at the end the run compares the
  identity (size, mtime, inode) and the sums of the tables with those it began with, and a moved one makes the next run take a new token and
  make the rooms again, whether the run finished or stopped, and the step is keyed by the sums the run began with. A run killed by a
  signal or ended by any exit other than a failed shard, lost parts or differing dials notes nothing: an edit made during it and put back
  is not seen.
- **8t room preparation** uses the same resolved prop list as the placement plan. In the exported record slot 3
  still carries poses. Slot 4 carries ordered prop names with placement suffixes removed. An empty list means no
  demand. An absent slot or null means resolve live. Portals and room-dependent bridge choices remain live.
  Current kit availability, variations, model tops and house meshes stay in the client. The loading counters
  separate demand, prefabs, models and houses.
- **Prop preload manifest**. 8t records the full catalogue order, including undrawn rooms. 8tp saves each
  room's ordinary names in its tile index row as it packs the tile. 8te combines these in first-use order,
  retaining counts and individual room entries for bridges, portals and unknown rows. The optional binary
  trailer after the final tile has a SHA-256 stamp named `prop_preload_v1`. Tile offsets exclude the trailer.
  The client requires matching catalogue order and room data, the standard overlay and coverage of current
  portals. Missing or incompatible manifests use the per-room path.
- **8t dressing appearance** uses the room palette, region, ground colour and canopy state before the kit split.
  Both kits must agree. 8tp interns equal descriptors in tile order. The reserved geometry record 65535 stores
  room-to-descriptor indexes and the descriptor array. A negative index means no dressing.
  The export stores the SHA-256 of rooms.var. The client hashes the compressed bytes on read. Only a
  matching pair and standard baked looks can skip checking prop inputs for each room. Dressing falls back
  to live inputs for missing or different stamps, custom looks, changed regions, raised trees or stand changes. The game still chooses trial wood, kit and
  resources and keeps feature dressing below the canopy. Look timings split lookup and construction.
- **8t floor numbers** (`room_tiles.floor_numbers`, one row per room): for each drawn room, land or water, whose floor needs a
  picture (road, border, shore or a water floor of terrain 4 to 6; a sea bottom needs none), the numbers `FloorNumbers` (`src/shared/rooms/floor_numbers.gd`) takes from
  the ground record before any dressing, with the kind the floor is drawn with (`numbers_as_drawn`: a floor the room's words name makes land CITY, `RoomFloors.drawn_kind()`, the rule `RoomMaterials.dress_floor()` uses too; a dry bed under a bridge takes neither the deck's stated floor nor its builders' floor, `RoomFloors.on_ground()`, asked by the numbers and by `RoomMaterials.floor_look()` alike; the names come to the step as the store pieces `room_floor` (key the room, value the name), put by step 5 from `room_floors.json`, whose writer `bake/rooms/room_floors.py` is the only one; a changed name wakes that room alone), their SHA-256 digest (the game computes
  it by the same code), the ground's own asks of the player's knowledge, and one more entry per combination of other answers (every subset of the asks a player can really answer otherwise, `RoomEmit.can_differ`: a secret way, a way not walked yet; an answer may bring a new ask, `FlippedKnowledge.of_all`) that
  changes the numbers. The shard prints the rows in all and the most asks in one room; no cap (a room with more than 6 asks is reported). Relief is not in the numbers: its light stays in the shader. The ground a space's footprint lays
  (`FootNumbers`, `src/shared/rooms/foot_numbers.gd`, the code `LocalSpaceRoot.build_ground()` uses too) has its own rows in the
  same kind, key `space:<id>#x,y,z`, only for a cell that needs a picture: shard 0 computes them in every run that reaches the
  shards (scoped or global) and the step writes only the rows that changed and removes the rows of a footprint that is gone (the
  keys it held are the list `room_tiles.file` `feet`). A change to `layout.var` or `room_rows.bin` moves the global part of the
  step's key, so the run is global and recomputes them. `8u` reads the kind.
- **8tp** (`bake/room_tiles/packed.py`): packs only the tiles that hold a changed room.
- **8te** (`bake/room_tiles/export.py`): `room_tiles.bin`, written only when the pieces' digest changed.
- **Traps**: 8t reads the props only inside 8's `overlay.var` (no bridge). It is to become Python (FEAT.586, rule 1.6 of
  [the rules of the bake](../contracts/bake-rules.md)). The file format: appendix.
- **Tickets**: PERF.36, FEAT.603.

### 8r: the wall facts

- **8r** (`bake/wall_facts/produce.py`, one Godot run of `produce.gd`): what each side of every drawn room is built as (kind, opening, door,
  height, material, the pieces of a long side), by the game's own `ShellFacts` with nothing found (`UnfoundWays`), into `wall_facts.bin`
  (`WallFacts`, `src/shared/rooms/wall_facts.gd`).
- **Read by** the game while it opens the map (`BakedMapLoad`). It works a room out itself only where a question that the file recorded
  for the room now has another answer (a found way, a visited room) or a listed opening changes it.
- **Hard part**: no wall in the file may show a secret. Every row is made with nothing found; a room that asked about an unfound way carries
  the question beside the row, so the file does list those ways, as `edges.var` already does. Step 10 checks the walls (the check `wall_facts`):
  a face hidden from its room names no exit; a way hidden from both its rooms opens, has a door or mouth, or lacks its wall only where
  the edge's own answer for the unfound way says so (a room without any wall, and a front where the house itself stands, tell nothing by it).
  Ways up and down are not in the file: a wall that asks about one stops the step.
- **The solid arrivals**: a closed, laid wall where a way only arrives. The step reads them from the header of `side_pieces.bin` through the
  game's own reader (`SidePiecesFile`, which refuses another schema).
- **Whole map each run**, 24 s of rules: Godot's start and the reading of the world take as long, and the side of one room asks its
  neighbours. The step does not run when nothing it reads changed.
- **Traps**: a change of the wall rules in `src/shared/rooms` wakes this step, and the game shows it only after the bake. A room whose
  questions the file cannot hold stops the step by name.
- **Tickets**: BAKE.207.

### 8u, 8ue: the floor pictures

- **8u** (`bake/floor_pictures/produce.py`): reads only the store kind `room_tiles.floor_numbers`, its own GLSL (`land.*`, `water.*`), the
  material table `data/render/floor_tiles.json` (`kinds`, `road_styles`, `beds`, `worn`, `mean`) and `data/floor_pictures_layout.json`. One row per digest of
  the numbers in the store kind `floor_picture` (a picture or "needs none"; a sea bottom, terrain 7, has no row). A row's stamp holds the
  GLSL, the layout file, the code of the step with everything it imports and the Python and numpy versions (`manifest.code_key()`), the table rows its grounds and road styles use and the Mesa version; a digest whose stamp is the kept one is not
  drawn, a row no room uses any more goes. The drawing is Mesa's software renderer through EGL (no graphics chip, no Godot); a missing
  renderer, a ground kind or a road style the table lacks stops the step with a sentence. The pieces go to workers forked by
  `bake/shared/piece_runner.py` (`as_done`; rule 3.5): the parent never holds a GL context (the Mesa version is learnt in a worker) and each
  worker sets one BLAS thread, so 1 and 8 workers give the same bytes; each picture is saved as it is taken, so a stopped run goes on.
  The numbers `weathered`, `floor_kind` and `culture_floor` (the last three of `FloorNumbers.PARAMS`, worked out by `FloorLook`,
  `src/shared/rooms/floor_look.gd`, for 8t and the game alike; false or 0 is left out) reach the GLSL as uniforms: a weathered room (a water room too: its bed and bank) takes the
  worn rows of the table (`worn`) for its own and its ground colours, as `FloorSlots` does; a road keeps the plain row (a paved road on a weathered culture floor is plain grass) and breaks its joins between grounds (`crisp`, `ragged` into the shares of `where`,
  `grit` into the factor of `shade`, reach 1.8, from the noise picture `noise_picture.py`), a paved road on a floor that is no laid stone
  is drawn as road in the colour of `setts_road` or `field`, and a water room's bed is the table's `beds` row for its floor kind.
  `land_round` (the last of `FloorNumbers.PARAMS`; `FootNumbers` sets it to `GroundKinds.LAND_ROUND` for a footprint cell with any land side, a room never has it, as the old shader gave it to footprints alone) rounds the corners and widens the sweep of a footprint's cut. `culture_floor` holds the look of `CultureFloors` (1, 2, 3), whatever the player's switch for culture floors says. A redraw writes what it drew. A land room or footprint cell with any `land_sides` always gets a picture (its cut, flag 8 or 16).
- **8ue** (`bake/floor_pictures/export.py`): `floor_pictures.bin` (`FLP1`, rows sorted by digest, one zstd frame per picture: all mips of
  `where`, then of `shade`; the layout is `data/floor_pictures_layout.json`, written by `bake/floor_pictures/file.py` alone), only when
  the rows, the layout, the writing code or the Python and numpy versions changed.
- **Traps**: the noise picture is a stand-in for the engine's `LandBind.noise_image()` (FastNoiseLite, which needs Godot): the broken joins
  are the old ones in kind, not in every flake. A water room of terrain 4 to 6 has bed as slot 0 and bank as slot 1, `where.a` the shore margin; the 4 water rooms that cut land
  keep the land share in `where.b` (flag 16).

### 8m: the room table

- **8m** (`bake/rooms/map_table.py`): `map.var`, the seed as the columns the game's `RoomTable` holds
  (`src/shared/map/room_table.gd`), read through `bake/layout_py/map_catalogue.py`. It reads the seed and `map_lineage.json`.
  Only 9, 10 and 11 read its file, so it wakes no calculation. It is a step of its own for that reason: every other step that
  reads the seed also feeds later steps, and a file written there would tie the two reasons to run together.
  The head holds the format's number and no sum of the seed: the game takes the file only where the number is its own and step
  9's `manifest.json` names the seed it reads and this file ([map seed](map-seed.md)), else it reads the seed's text (an edited
  checkout, the bake's own Godot steps).
- **Redo**: whole map after any edit of the seed, of `map_lineage.json` or of `way_shapes.json` (its reader stands in the code
  8m imports), 4.4 s (one run by hand on a busy machine), of which the parse of the seed alone takes 2.0 s. The whole map is
  needed because the answer is one file: rooms share their records, exit sets and names by number, and a new or dropped record
  moves the numbers of the rooms after it. Equal bytes are not written again.
- **Tickets**: PERF.168.

### 9, 10, 11, 12: manifest, verify, place, push

- **9** (`bake/bake_inputs.py release`): `manifest.json`, the sums of every input and output and every earlier step's record
  of the code it ran and the data it read (its `in/done/<tag>.json`, the `("done", "*")` read); it runs again when one of
  those records moved.
- **10** (`bake/tools/verify.py`): judges the far levels and the manifest's sums. Each check's verdict is a piece, reused where the check's code and
  reads are unchanged. The other checks ran in 3y, 7y, 7sy, 7ky and 8y: 10 reads their verdicts back, and a verdict missing or made on other
  files fails (`checks.Judged`). A pass writes `verified.json`. A new check gets its place in `STAGES` of `bake/verification/checks.py`, in the
  first step behind the last writer of what it reads, and its row in `data/verify_bands.json`: only the verify's steps read it, while `data/count_bands.json`
  is an input of step 5, and a change of it bakes the land again.
- **11** (`bake/place.py`): copies the release into `data/world/.next` and renames the files in one by one, `manifest.json`
  and `verified.json` last; a half-placed world has no stamp, and `tools/store_check.py world-pending` refuses it.
- **12**: `tools/store.sh push`.

## 4. Stage dependencies and remaining migrations

| Source | Why it exists | Still needed? |
|---|---|---|
| 6e, 6w, 8s and 8 each run the Godot layout | the layout is game code; each step needs it on a land | No: 6e and 6w lay out the same state on the same land (the land plan's dumps: every boundary equal); 8s and 8 both use the final land. Two runs would do. |
| Godot steps (8g, 8f, 8r, 8t) | the game runs the same code live (GroundRaster, the land shader, ShellFacts, RoomFloor) | 8g, 8f and 8r: yes, by decision (rule 1.6 of [the rules of the bake](../contracts/bake-rules.md)). 8t: no, it is to become Python (FEAT.586). |
| Files beside pieces | the migration (FEAT.586): Godot reads files, the land stages read files | No: two truths for one fact. 2p, 3, 3l and 3r write both; 5 writes 4.5 GB of intermediates. |
| The props bridge | Godot steps cannot read the store | Only while a Godot step reads props: 6e, 6w, 8s and 8 (8t reads them in 8's `overlay.var`). |
| Three code keys | the runner, `needs.py` and the transformers each grew their own | One would do (candidate 6). |
| File caches with their own keys | speed before the store existed: story cache, Arda cache, call caches | ADR 0328 says no; being moved into pieces (FEAT.586). |
| The sandbox (bwrap) and folder checks | steps read each other's scratch and the last release | Yes. They cost 0.4-5 s a step and have caught real breaks. |
| One list of layers: the found layer, the hand layers | Authored changes are reversible and traceable. The map seed owns the grid. | Yes. Authoring owns the refresh (ADR 0352). |
| float32 exactness in ports | a port proves byte equality with the Godot it replaces | Only during the switch. After it, only where the game still computes the same fact live. |
| Non-release tiers of `world_bake.py` | the baseline, which makes the paint, the cover, the sides and the cave shell in the land's own run | Doubtful: two code paths for one job. |
| Two incremental frameworks | the transformer driver came first, `Dirty` later | One would do. |
| JSON beside binary twins | tools read JSON, the game reads `.var` (ADR 0262) | Open in ADR 0328: list per exporter which JSON a tool really needs. |
| Declarations in five places | `RELEASE_STEPS`, `folders.json`, `STEP_CODE`, `bake_inputs.INPUTS`, `manifest.OUTPUTS` | Each is checked, but a new step touches all five. |

### Simplification candidates, by payoff

1. **One land-mode layout run instead of four.** Merge 6e and 6w into one step on step 5's land, and 8s and 8 into one with
   the cave shells, as part of the Python port or before it. Why: four whole-map Godot layouts (about 93 + 228 + 201 + 102 s
   cold) compute two states. Effort: medium (the port plan already shares one land layout). Risk: low for 6e+6w (their
   dumps are equal); medium for 8s+8 (8 uses the stored placements).
2. **One land stage.** Done (BAKE.102, ADR 0523), and simpler than planned here: no notch is cut for a ledge any more, so the second
   pass over the land, its hand-over between the stages and the `planes.world` pieces are gone. Step 8s plans the ledges on the final land.
3. **Retire the non-release paths of `world_bake.py`.** The `baseline-*` tiers, `--surface quick|off`,
   `--planes-faces misty|off`, `--surface-cache`, what the land's own run still makes without `--tile-pieces` (paint, cover, sides, cave shell), the scratch ways store. Why:
   two systems side by side (AGENTS principle 1); only the release path is the product. Effort: medium (`bake/baseline.sh`
   moves to `release.sh --out` or goes). Risk: low to medium.
4. **The file caches into the store.** The story cache, the Arda cache, the
   `bake-calls`/`bake-tasks` call caches: each has its own key and its own folder. Why: ADR 0328 decision 3; each is a place
   a stale result can hide. Effort: medium; in progress on the FEAT.586 branches. Risk: medium (resume must stay byte-equal).
5. **Fold step 4 into its readers.** Done: step 5 makes the settle input from 3l's and 3r's pieces
   (`bake/room_rules/settle_input.py`); the census and its rect parity check are gone.
6. **One code key.** Let the runner's `done.json` use the recorded code sets (`code_ran`) that `Dirty` uses, and derive
   `STEP_CODE` from the same, or the reverse. Why: today a step can be "done" by one key and dirty by another, and every new
   step is declared in five places. Effort: large. Risk: high (a wrong key silently reuses stale results).
7. **Drop the props bridge for 8t.** Done: 8t reads the props in 8's `overlay.var`; the bridge goes with the last ported
   layout step.
8. **Files only at the end.** Stop writing `people.json`, `rooms.json.gz`, `front_stairs.json` and `edges.json.gz` for
   other steps once their readers read pieces; keep only the game's exports. Effort: per reader, part of FEAT.586. Risk: low
   per step.
9. **One incremental framework.** Express the transformer driver's wakes on `Dirty`, or the reverse. Effort: medium. Risk:
   medium.

Not candidates: the folder rule and its checks (cheap, they find real breaks); the piece store itself; one writer per kind;
the overlay layers' provenance.

## 5. Migration state (end of 2026-12-13)

The plan and the tickets are in [the bake track](../plan/bake-track.md); this is only where things stand.

- **On main** (12-13): off Godot are 1m (FEAT.607), 1t (FEAT.598), 4 folded into 5/7 (FEAT.600/586), props (FEAT.606),
  1/1s out of release (FEAT.605, ADR 0352), 3l, 6e, 6w, 8s and 8 (FEAT.599, FEAT.601); step 7's tail is split into 7p,
  7v, 7c, 7s and 7k (FEAT.604) with resumable checkpoints; 8f redraws by the shader's bytes and the driver (FEAT.602,
  ADR 0350), fed by 8g.
- **Still Godot on main**: 8g, 8f and 8r by decision, 8t until it is Python (FEAT.586).
- **Still writing files that other steps read**: 3r (`rooms.var` for Godot 8t), 5 and the steps on its land (`7`/`7p`/`7c`/`7s`/`7k`, plus `8w`'s `ways.json.gz`/`.var` for 8 and 8t) (FEAT.586). 2p, 3l and 6e hand off through the piece store only.

## Stale places in older docs

- [bake-track.md](../plan/bake-track.md) section 4 (dated 12-12): 1m, 1t and 4 are done, and 1t and 4 are Python.
- ADR 0328: its consequence "the file-copy keep (`bake/shared/step_keep.py`) goes" is done; its rule that only the exporters
  at the end write files does not hold yet for 20 steps.

## Appendix: the tile formats

- **The tile store format** (PERF.36, `bake/tiles/pack.py` writes, `TileStore` reads; facts row `tiles.store`): magic
  `TIL1`, u32 length of a JSON header, the header (`tile` units, `materials` keys, per frame and storey the tile cells as
  [offset, packed, raw]; the cave shell adds its rooms, doors, halls, sights, formations, secrets and fields), then the blocks,
  each zstd 19 on its own. A tile is a run of sections, each u8 tag and u32 length: **G** geometry (u32 record count, per
  record u16 room, u32 length, JSON: the room's batches' records in order, each its part and the material's per-room
  parameters, place and visibility; then batches: u16 room (0xFFFF the whole tile), u16 material index, u8 layer bytes,
  u8 flags (1: uvs, 2: uv2), u32 points, u32 indices, 3 x i32 base in 1/64 unit, [2 x i32 uv base], [2 x i32 uv2 base],
  then delta-coded byte planes: x, y, z (u16), octahedral normal (2 bytes), tone (3 bytes, 128 a 1.0), the layer bytes,
  [u, v (u16, 1/4096)], [u2, v2 (u16, 1/1024)], indices (u16)); **I** instance rows (u32 rows, 3 x i32 base; planes of room, model key index,
  position u16 x3, turn 4 bytes (yaw u16, or a quaternion 4 x i8 with flag 1), scale u16 x3 (log2 x 4096 + 32768),
  colour 3 bytes, flags (1 tilted, 2 behaves, 4 pick target, 8 shadow)); **P** placement rows (u32 groups of u16 room,
  kind, own, extra; u32 rows, 3 x i32 base; planes of position u16 x3, yaw u8, scale u8 (log2 x 32 + 128), colour 3 bytes,
  class u8, rank u16, start u8 (255 a 1.0)). The cave shell's tiles hold G only; its formations and fields stay blocks of
  their own in the same file. A worker reads and unpacks a tile (`CaveShellMeshes.batches_of()`); its meshes are made on
  the main thread (`meshes_of()`): the headless dummy renderer is not safe for meshes made on workers (PERF.36 slice 1).
- **The room tiles** (`room_tiles.bin`, PERF.36; facts row `room.static_geometry`): RTL1, binary sorted tables then the
  tiles' zstd blocks (`bake/tiles/pack.py write_rooms_file()`, read by `TileStore.read_rooms()`): a string table, the stamps
  (each producer script's sha256 and the distance dial's), tiles sorted by (frame, storey, tx, ty) with offset and sizes,
  rooms sorted by id (tile row, index in the tile, families: ground, trees full, trees light; 8 bytes of the room's overlay
  digest; its questions), and the questions (way unknown, way shown, sees room: the answer the bake's knowledge gave). A
  tile holds a **K** section (its own material and placement kind keys), G (each room's record: Variant bytes, one slot a
  family) and P (the trees). `RoomTiles.usable_row()` reads a room when the code stamp holds, its overlay digest is the
  game's and the player's knowledge answers its questions alike.
