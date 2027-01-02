---
status: current
checked: 2026-12-21
---
# World streaming

How the baked map gets to rooms on screen, and how that stays smooth while the body moves. The bake has laid the
map out; the game reads that layout on a loader thread and never lays a map out itself. The window then keeps the
rooms round the body built in detail, keeps frames it
has left built and hidden, and builds ahead what the body can reach. The distant map and the land draw the rest.

## File map

| Path | Role |
|---|---|
| `src/runtime/app/startup_watch.gd` | `StartupWatch`: `begin_load()` starts the loader thread, `finish_load()` takes the result up on the main thread, `watch_startup()` follows the settling steps |
| `src/runtime/app/baked_map_load.gd` | `BakedMapLoad`: `open_map()` on the loader thread, `commit()` on the main thread, `Options`, `Loaded` |
| `src/runtime/core/startup_monitor.gd`, `src/runtime/hud/loading_panel.gd` | the load's stages, their typical times and the `user://logs/startup.jsonl` log; the panel that shows them |
| `src/runtime/world/map_window.gd` | `MapWindow`: the rooms built in detail, the stream per frame, the frame cache, the rooms at rest, the reach preload |
| `src/runtime/core/frame_budget.gd` | `FrameBudget`: one budget a frame for streaming work; the long-frame log `user://logs/frames.jsonl` |
| `src/runtime/core/job_queue.gd` | `JobQueue`: worker jobs with owner stamps, taken up on the main thread; the first-run guard for godot#124010 |
| `src/runtime/world/frame_cache.gd` | `FrameCache`: frames and storeys put away, built and hidden; eviction, pins, freeing a few nodes a frame |
| `src/runtime/world/memory_budget.gd` | `MemoryBudget`: how many rooms may stay built beyond need, from RAM, settings and environment |
| `src/runtime/map/reach.gd` | `Reach`: the rooms the body can be in within X seconds of spammed moves, searched in slices |
| `src/runtime/session/move_queue.gd` | `MoveQueue`: moves sent to MUME and not yet answered, the line the reach raises |
| `src/runtime/rooms/room_plans.gd` | `RoomPlans`: a room built in steps, its floor arrays made on a worker |
| `src/runtime/rooms/room_phases.gd`, `src/shared/core/build_clock.gd` | timing marks inside a room's build, for the probes |
| `src/runtime/world/kit_warmer.gd` | `KitWarmer`: the kits' model files read in the background before the rooms that stand them; it also steps the drafts of shells, kit house fronts and legends' houses (`HouseDraft`, `LocalSpaceRoot.front_draft()`) and small outsides (`OutsideDraft`) a waiting space needs |
| `src/runtime/world/zone_preload.gd`, `src/runtime/session/zone_models.gd` | the models of the zones in reach made ready before their figures come |
| `src/runtime/world/instance_surround.gd` | `InstanceSurround`: ground, rock or sea round an instance's rooms; its mesh made on a worker and kept (at once under the headless display, whose renderer has no lock for meshes made on workers) |
| `src/runtime/world/map_horizon.gd` | `MapHorizon`: the distant map, one MultiMesh of every room of the level; level 0 made from a table on a worker |
| `src/shared/map/ground_table.gd`, `ground_input.gd`, `ground_raster.gd`, `src/runtime/ground/ground_takeup.gd`, `ground_jobs.gd`, `secret_ways.gd` | level 0's ground as data: the table from the baked room rows, the base raster, the jobs and their take-up |
| `src/runtime/world/world_terrain.gd`, `ground_textures.gd`, `ground_discovery.gd` | the land node, its textures, and the incremental path for discoveries |
| `src/shared/map/world_surface.gd`, `src/runtime/map/land_paint.gd` | the bake's outputs read on the loader thread (see "The bake's outputs at runtime") |
| `src/runtime/render/shader_warmup.gd` | `ShaderWarmup`: the Forward+ and Mobile warm-up, the count of kinds drawn but not held and its stage of the start record |
| `src/runtime/render/shape_library.gd`, `src/runtime/rooms/prop_detail.gd` | shared prop meshes; which prop pieces cast shadows and how far they are drawn |
| `src/runtime/render/renderer_choice.gd`, `src/runtime/render/render_path.gd` | the renderer chosen per adapter, the frame cap and render scale; which renderer runs and the sun's gain |
| `data/render/warm_kinds.json` (`tools/warm_kinds.sh`) | the warm-up's held set, generated (ADR 0271) |
| `user://renderer.cfg` | the project-settings override: renderer, frame cap, scale, memory settings |
| `tools/perf_probe.gd`, `crossing_probe.gd`, `reach_probe.gd`, `long_frames_probe.gd`, `batch_probe.gd`, `bake_probe.gd`, `pipeline_probe.gd`, `thread_bench.gd`, `export_bench.sh`, `export_runner.gd` | probes that print the numbers; none is a test |
| `tools/room_fingerprint.gd`, `tools/batch_captures.sh`, `tools/capture_diff.py` | a room's whole build as text; batching on and off as captures, and their diff |

## Loading a map

`run.sh` passes the seed directory from `map.conf` (or `MUME_MAP`). `MapExplorer` uses the shipped
`res://data/map` if the saved path is not a seed. An explicit `--map=` overrides the selection.
`data/world_overlay.json` (`OverlaySchema.GAME_OVERLAY`) is the default overlay path the game names; it is no layer of the baked world and nothing reads it at load.

`StartupWatch.begin_load()` builds `BakedMapLoad.Options` on the main thread and runs `BakedMapLoad.open_map()` on a
`Thread`. The stages, in order, each reported to `StartupMonitor` with its id:

| Stage id | What | `Loaded.timings` key |
|---|---|---|
| `map` | `BakedWorld.parse()`: the rooms and exits of the seed | `parse_ms` |
| `overlay` | `BakedWorld.read_overlay()`: the layers as the bake merged them | `overlay_ms` |
| `land` | `WorldSurface.load_file()`; kept for the next map in the run | `land_ms` |
| `layout` | `BakedWorld.lay()`: the baked places of rooms and spaces, then the baked edges and `SettledLand.settle()` | `layout_ms` |
| `ground` | `Options.ground_prep` = `GroundInput.of`: level 0's table and roads | `ground_ms` |
| `edges` | `Options.edges_read`: the baked sides, walls and doors | `edges_ms` |

A map with no baked layout or edges of its own fails the load with the reason. A land that does not fit the map is
left out.

`finish_load()` runs on the main thread when the loader returns. It configures Discovery, calls
`BakedMapLoad.commit()` and makes a new `MapWindow`. Then it hands the ground to `MapHorizon.take_ground()`
and calls `window.configure()`. It builds the horizon (meshes on a worker) and configures `WorldTerrain` with the
surface (only where `MapBake.fits(surface, catalogue)`). Last it calls `navigator.confirm_room(first, true)`. Then the
settling stages run over frames: `minimap`, `rooms`, `tiles`, `models`, `distant`, `mask`, `graphics`, `horizon` and
`renderer`. Each start and end is a line in `user://logs/startup.jsonl`, which keeps 200 runs and holds a final
`settled` line.

A changed layout reaches the game with the next bake. 
## The bake's outputs at runtime

The world bake writes `data/world`. The bake itself is in `bake-pipeline.md`. Its large outputs are the **world pack**.
That pack is not in git: `tools/store.sh pull` puts the version named in `data/store.json` in place
(`docs/setup.md`, "The packs"). `world.json`, `bake.json` and the hand files stay in git. Every runtime reader keeps
`res://data/world/...`: the shipped layers are coupled to the build.

| File | Read by | When |
|---|---|---|
| `world.json` | `WorldSurface.load_file()` | loader thread, once a run; it names every file below |
| `height.bin`, `height_fine.bin` (optional), `classes.bin`, `ground.bin`, `cuts.bin`, `massifs.json` | `WorldSurface` | the same read |
| `surface.json`, `surface_mask.bin` | `WorldSurface` (plates, ownership) | the same read |
| `water.json`, `water.bin` | `WorldSurface` (reaches, runs), `WaterReaches`, `WaterFlow` | the same read |
| `sea_mask.bin`, `sea_mask.json` | `WorldSurface.load_sea_mask()` | the same read; ignored if its `classes_sha256` does not match `classes.bin` |
| `heights.json` | `WorldSurface`, `HeightStory` | the same read |
| `paint.bin`, `paint_classes.bin`, `paint_ways.bin` | `LandPaint.take()` | when the land is configured |
| `land_place.N.bin` | `LandPlace.open()`, tiles on workers | when the land is configured; tiles as the camera moves |
| `exits.json`, `features.json.gz`, `rule_settings.json` | `ExitDatabase`, `FeatureLayer`, `RuleSettings` | on their first use |

Without the files the surface is not loaded ("no land: …"); for a map it does not fit (`MapBake.fits()`) it is
loaded but unused. Either way the rooms stay flat.

## The window

`MapWindow` draws one frame (the world, or the local space the body is in) and one storey range. It holds:

- **The rooms drawn** (`window_rooms()`): every room of the frame whose rectangle meets the square `radius` cells round
  the body: the Graphics preset's row `DrawReach.window_cells()` (PERF.86: 5 cells on the laptop preset and Minimum, 8 on
  Balanced and Full; a change applies while running, `follow_reach()`). The rooms not yet built wait nearest first by rings
  from the body (`nearest_first()`), and on a walk the rooms beside the body stay ahead of the rooms along the way
  (`beside_first()`); the rooms of the typed line's next `CRITICAL_STEPS` steps that are pending come first behind the body's own room (`ReachPreload.into_first()`, ADR 0532). It takes at most `limit` = 289 (all storeys drawn together) and never a deathtrap. The storeys run
  from `floor_storey()` up to the body's. In first person the reach is `EYES_REACH` = 5 cells in the open and
  `EYES_REACH_INSIDE` = 2 under a roof or rock. An instance's storey of up to `WHOLE_STOREY_MOST` = 320 rooms is
  built whole (`storey_reach()`) where the preset's row `DrawReach.whole_storey()` says so (Balanced and Full); on the
  laptop preset and Minimum a town of its own follows the window's cells as open land does (PERF.43).
- **The far ring** (`far_rooms`, PERF.43): the drawn rooms within `DrawReach.far_cells()` of the body (7 / 12 / 15 cells
  from above, 6 / 10 / 15 through the eyes), on the storeys the window draws, made in `stream()` after a step
  (`follow_far()`) by `FarWalk`, a walk over the map's cells from the body outward that stops after `FAR_SLICE_USEC`
  (0.7 ms) and goes on later; the lids and then the spaces follow, in the same slice when time is left. While there is
  something to walk, `far.rooms` waits for a turn at `PRIORITY_ROOFS` (`stream_far()`, and the early return of `stream()`),
  so frames that are always full still serve it; a leftover smaller than its slice is used and does not cost it its place.
  The sets in use change only when a walk is over (`take_far()`); a walk the body has stepped away from is finished first and the next begins after it, and
  one that no longer fits (`fits()`: the map, the frame, the storey, the camera, the cells) is dropped. On a frame or
  storey switch, on a reload and on a jump out of the walked ring (`FarWalk.outrun()`) `leave_far()` empties the sets, and
  until the next walk is over (`far_unsure`) every lid and space model that stands stays, so a frame shown again from the
  cache keeps its own. Meanwhile the sets fill as the walk goes, nearest first (`show_far()`), and the lids it has met are
  queued after every slice (`WindowRoofs.want_lids()`). Only `follow_far()` lets far
  lids and far spaces go: the whole lid pass queues a lid no room wants (`roofs_dirty`) and `sync_spaces()` keeps the
  spaces the far ring held. Past the window a room is not built: its building's lid (`WindowRoofs.follow_far()`, queued through
  `roofs_dirty`, never built in the step), the model of the space it leads into (`LocalSpaces.follow_far()`, through
  `spaces_waiting`), the bake's sides (`SideDraw`, to `DrawReach.far_reach()`) and the forest band stand in for it, over
  its flat tile of level 0. The walls come by whole tiles of 64 units, so they stand past the ring's cells; a building
  has its lid wherever its walls are drawn (`walled_rooms`, asked of `SideDraw.walls_reach()`, the walls' own question,
  with their margin for a tile that already stands; MAPEDIT.1620). The lid and the model are the same nodes before and after its rooms are built; no camera
  range ends them (FIX.552). Outside the window's square the far ring's meshes draw a coarser level by the preset's row
  `DrawReach.far_bias()` (`follow_window()`): it keeps the layers in a field of 32-unit cells by their plan when they
  enter the tree and, when the square moves, writes `lod_bias` only on the layers of the cells the old or the new square
  crosses, and only where the value changes; on Full (bias 1.0) it does nothing (scope `far.bias`).
- **The dial's sizes and the mesh levels** (PERF.178): Godot sees neither an instance's scale nor the shader's shrink, so
  a dialled batch carries the largest size one of its pieces can have before the next count (`DialLevels`) as a share of
  its level bias. `DrawReach.settle()` is the one writer: own scale x dial share x ring share (facts row `level.bias`).
  Rooms are sized with the ranks' count (`DialFollow.count()`), the forest band's and the ground cover's chunks by
  `ChunkLevels`, when the figure moved `SLACK` / 2, the zoom entered another band or the numbers changed; a room that
  joins the window (`wake()`, `show_frame()`, `create_room()`) is counted alone, for the place the others were counted
  for (`DialFollow.arrive()`). A room or cell holds one place on the dial (`DialLevels.moves()`): nearer it is taken at
  once, rounded towards the figure by `STEP`; farther only past `border()`, the most one count's border can change it by
  (a zoom band or `SLACK`, from the dial's own numbers), so no level goes back and forth. While that place holds, no
  batch is walked. Off with the dial, through the eyes, beside the figure, and for pieces that keep a full length (line
  classes). `#dial levels-off` and `frame_cost_probe.gd --dial-levels=off` draw without it (`DialFollow.levels_wanted`,
  no number of the dial: the stored dressing and the forest band stay as they are).
- **The grid guides** (`WindowGuides`): one MultiMesh under the window while the grid is on, filled from the owner pass
  (`update_owners()` records which sides show a guide); none while it is off.
- **The rooms at rest** (`resting`): rooms built and hidden that left the window or were built ahead. `wake()` takes
  them back unchanged. They hold while the map, overlay, layout version, origin, frame and Discovery revision hold
  (`check_resting()`).
- **The spaces' roots**: those the window stands for (`space_roots`), and those at rest or built ahead
  (`resting_spaces`, `spaces_ahead`). A miniature's lid is placed in the frame its rooms are drawn in
  (`LocalSpaceRoot.fit_lid()`), whichever frame the window shows when it is built (FIX.1490).
- **The rooms retiring**, freed while the frame's stream slice lasts.

**Everything drawn again** (`reload_visuals()`: a profile taken, Discovery switched, one of its options or a graphics
setting changed) lets the rooms, lids and spaces' roots go and fills the window as an arrival does: the spaces wait in
`spaces_waiting` too, except the one the body stands in or before. The house plans (`BuildingIndex.configure()`) are worked
out again only where the map, its layout, land, sides or edges changed (`stands_on()`); what is discovered changes only the
doorsteps (`renew_approaches()`). The tables this throws away (the minimap's cells, the prepared wall facts) are cleared on a
worker by their owners (`Minimap.invalidate()`, `WallColumns.forget_all()`), PERF.215.

A step (`refresh(id)`) builds the room stepped into at once and nothing else in that frame. `stream()` in
`_process()` does the rest under `FrameBudget` (PERF.88, ADR 0313). Every streaming owner takes from one slice a frame,
`FrameBudget.stream_slice()`: the preset's target held time (`DrawReach.STREAM_TARGET_USEC`: 12 ms on the laptop
preset, 15 ms otherwise, ADR 0251) less the base held time of the frames before (an average of each frame's held time
with its streaming taken off), between `SLICE_FLOOR_USEC` = 4 ms and `SLICE_CAP_USEC` = 12 ms. Slow frames shrink the
slice, so the work spreads over more frames. Combat, an enemy, traffic or a backlog keep their small allowance
(`PlayPacing`). The owners ask in this order: the kit warmer's scan, the walls and
ceilings, the plans laid, the rooms woken from rest, the rooms built (the reach's critical rooms, then the window's),
the lids, the spaces, the stand-ins renewed, the rooms retired, the distant map, the reach's search, the surround
gathered ahead, the rooms built ahead, the mobs; beside the window the land's ring-0 tiles, the cover, the exit lines and
`KitLoad`'s swaps take from the same slice (`FrameBudget.left_now()` / `charge()`). A piece starts only while some of
the slice is left; nothing is forced, and no owner has a slice or a count of its own. The frame's mode (`step`,
`filling`, `rest`) only labels the frame in the log. The step's own work (`refresh()`) is charged before and leaves
the rest less.

A frame or storey switch, or an arrival, that leaves at least `NOTICE_ROOMS` = 30 rooms to build announces it
(`building_place`, the line `Building PLACE: N rooms, over the next frames...`, then `place_built` and
`Built PLACE ...`) and never holds the view or raises the fill budget (`holds_arrival()` returns `false`; the user,
2026-12-19: you are instantly in, can see some things and move, and text and commands stay responsive while the rest
streams under `PlayPacing`).

`FrameBudget` writes a long frame as one JSON line to `user://logs/frames.jsonl`. A frame is long when its work is
over `LONG_FRAME_USEC` = 25 ms, or the whole frame is over that (or the paced frame plus 8 ms). Scopes
(`open()`/`close()`, static `begin()`/`end()`) name main-thread work outside the budget, so a long frame names its
owner.

## Preparing nearby rooms

At startup Auto checks available memory again on the active adapter. When the estimated whole-world
preparation exceeds the allowance, it prepares floors and dressing in distance order from the starting
room. The fraction uses row counts as a cost estimate. Distant tiles keep their source bytes in RAM so
travel can build them without reading the file again. A manual whole-world setting takes precedence.
Optional landscape features join the dressing cache key so switching them on can rebuild the plan from
its retained record. The selected character models stay ready before Play.

When swap or low available RAM suggests a texture may have been paged out, the game first reads
its pages on a worker. The render loop can continue showing the current texture until the worker
finishes and the requested detail still fits.

## The frame cache

Nothing is freed when the window switches frame or storey. `switch_frame()` calls `put_away()`: `hide_frame()` hides
the frame drawn and gives it to `FrameCache.put()` under `key(frame, storey)` with a stamp. The entry wanted is taken
and shown (`show_frame()`), or the window fills as usual. An entry holds a `FrameState` (`src/runtime/world/frame_state.gd`):
the dictionaries `views`, `resting`, `roofs`, `space_roots` and `masses` of nodes that stay children of the window, with the
sets still to look at (`stale`, `stale_roofs`, `owners_dirty`, `roofs_dirty`), the faded rooms and `ahead`. The window and
each subsystem `stash(state)` their own when the frame is put away and `restore(state)` them when it is shown;
`tests/frame_state_smoke.gd` holds every field to the round trip. `InstanceSurround.forget()` follows
`FrameCache.released`. The wall tiles and the cave shell belong to a frame, not to one storey of it: `SideDraw` frees
them once a frame is not drawn and the cache holds no storey of it the body has been in, judged in `drop_unkept()` after a
frame switch or a release, never inside one (`tests/side_release_smoke.gd`). A storey only built ahead has no walls yet and
holds none, so what stays does not depend on whether the reach fills the place again before the walls are judged (FIX.1581).

- **The stamp.** Another map or origin drops everything. Another overlay, layout version or Discovery mode means the
  entry is not shown. Rooms found since the stamp's Discovery revision, the rooms beside them, and rooms `rebuild_rooms()` named while hidden (`mark_rooms()`) become stale. They show
  until rebuilt, nearest first. Over a quarter of the entry stale means the whole entry is rebuilt.
- **Pins** (`pin_way_out()`): the frames on the way out of the room drawn, and out of `body_pin` (a ghost's body).
  Also the frame last left if it held at most `LEFT_PIN_MOST` = 160 rooms, the frames of spaces whose anchor the
  window holds (`at_hand()`), and the entry about to be shown (`hold()`).
- **Eviction** (`trim()`): nothing goes within the room budget. Over it, the cache evicts least lately put away
  first, down to `LOW_SHARE` = 85 % of the budget. Speculative entries (rooms built ahead into frames never drawn) go
  first. What is evicted goes to one list. `MapWindow.free_evicted()` frees it at `FREE_PER_SECOND` = 180 nodes a
  second: at most `FREE_MOST` = 24 a frame and `FREE_USEC` = 1.5 ms. Under the low-water mark it frees eight times as
  fast. A frame evicted and entered again is built by the fill, never at once.

## The memory budget

Every five seconds `MemoryBudget.read()` budgets half of available RAM plus the estimated memory
of retained rooms after reserving the larger of 1.5 GiB and 5% of physical RAM. It adds back only
retained rooms. Other allocations, including shared GPU memory, already affect available RAM.
At or below that reserve the cache releases unpinned entries. Heavy swap near the reserve also triggers release.
As rooms fill, they can borrow up to a further quarter of the smaller surplus seen over two
samples. The loan is bounded by half the existing room estimate and leaves another reserve
above low water. A large swap footprint suspends borrowing. Swap never adds to capacity.

The RAM share defaults to half of physical RAM. Set it in `indemma/memory/cache_ram_mb` or with
`--cache-ram=` in MiB or as a percentage. The smallest applicable limit wins, including
`INDEMMA_ROOM_BUDGET_GB`, `indemma/memory/cache_max_mb` and the command-line overrides.
Graphics presets leave cache limits alone. Existing saved limits, including older preset values,
continue to apply until cleared. Without an availability reading the fallback ceiling is 4 GiB.
A machine below the 14 GiB RAM recommendation still starts.

The models cache holds every model the world can use, with no size limit (ADR 0404 as amended): `ModelPreload.listed()`
takes the placed models of the release first (`data/render/placed_models.json`, the read order only, refreshed by hand
with `tools/asset_list.py placed`), then every model with a stand-in row (`data/render/model_stand_ins.json`), the room
pictures (`data/places/room_art.json`) and every shipped model file under `assets/` (texture variants and tiers
excluded, as `ModelTextures` picks them). The doll and the roster preview draw the High copy of a body, so the step
also keeps that copy for each saved character (`ProfilesController.keep_figures()`), not for every player body: all of
them would take about 0.8 GB of video memory. The "Loading models" step keeps them all (`KitLoad.keep()`, behind every read
a room asks for; the 60 s release passes them over). RigPool takes its bodies from KitLoad (`KitLoad.loaded()`) and
reads none itself (FIX.1198). The step ends once every one is in, the rooms around the body are built and no stand-in
waits; Play waits for it, shaders may not (ADR 0242). Its line reports the RAM and video memory the game holds then.
From then on `KitLoad.watch_reads()` looks over every model file a slice a sweep: a file that came into the resource
cache after the step, read by KitLoad or by anyone, is counted once as `after_ready`, warned of, written to the
startup log as a `models_late` row (the settled row and the "Start-up" line carry the count) and makes a tour fail
(`MODELS_LATE` line, exit 1; `tools/perf_tour.py add` refuses the run). Each session opens the reader
(`KitLoad.open()`, from `ModelPreload.begin()`); an ask on a closed reader is an error once.

The models are read on KitLoad's own reader thread (`KitLoad.Reader`), never on the engine's worker pool, whose
low-priority lanes the shader compiles fill on a cold start (FIX.1196). A file whose resources connect `changed` while
they load (an animation library: doors, chests, bodies) finishes only after the main loop's next turn, so the main thread
never waits on the reader: a window replaced (another map loaded) leaves the reads under way, and whoever waits for
them gets them from the later polls, since the waiting materials and meshes outlive the window (`ModelMeshes`, the land
rings); `close()` stops the reader and joins it only once it is idle, and the quit lets frames run until it is
(`MapExplorer`); every Exit (the window's, the menu's, the start screen's) is that one close request. Such a file arrives
one frame late. The game's own pool work (JobQueue, the tile rings) runs at high priority, at most `Workers.queued_most()` jobs at
once (half the pool, at least two threads left to the engine); a job over the bound waits for the next `poll()`.

Rooms use an estimate of 1.1 MiB each. The entry budget grows by one per 58 rooms with a minimum
of 12 entries. The room count still applies. Without RAM figures the default is 450 rooms.

## The reach preload

With `reach_enabled` (on unless `INDEMMA_REACH=off`), the window keeps built every room the body can reach within X
seconds of spammed moves. It assumes `Reach.STEPS_PER_SECOND` = 4.

- `Reach` searches breadth first over the exits the character knows (`MapCatalogue.known_targets()`). Doors count as
  open. A way up, down or into another frame counts as a step. Deathtraps and undiscovered rooms are left out. The
  search runs in the frame's stream slice after a step.
- X runs between `reach_seconds_least` = 3 and `reach_seconds_most` = 10. It is cut by `reach_allowance()`: half of
  what the cache's low mark leaves beside the rooms drawn and pinned. The floor is `REACH_FLOOR_ROOMS` = 200.
- Rooms of the frame drawn are built hidden into `resting`. Rooms of another frame or storey within `CROSS_STEPS` = 12
  are built into that frame's cache entry (`FrameCache.add_room()`, speculative). So are the rooms drawn on arrival
  in `ENTRY_VIEWS` = 3 nearby frames.
- Order (`plan_ahead()`): the first `CRITICAL_STEPS` = 4 steps whatever the budget, then the rest graded by
  distance, all from the frame's one stream slice. Moves typed ahead (`hint_moves()`, from
  `MoveQueue` through the navigator) raise the rooms along their line.
- The reach waits while the start's first view is held for the shader warm-up (`reach_waits`).

**The room ladder** (`RoomLadder`, ADR 0313). Every room is built in rungs: the far ring stands in (level 1), then
its shell (2a: facts, ground, each side, the tail, the ways, then the plans' floor and cover laid and the walls raised),
then its props (2c: props, gems and zone dressing, then abutments, mobs, lava, ice). Each piece is one call of the
ladder's `step()`, which runs first in the window's frame and takes the frame's stream slice: a room wakes (is drawn
and its far tile collapses) once its shell is laid, then plans are laid, then the next room's shell pieces (the window's
rooms in `pending` order: the body's room first, then the walk's order, then the rooms built ahead for the reach), then
props. Rung first: no props are laid while a room of the window waits for its shell. A room that leaves the window is
cancelled before it is finished. `rung_of(id)` owns fact `room.readiness`. A piece over 4 ms warns
(`ladder.over room:rung` in the frame log); nothing is forced. `build_now()` is the same pieces at once (an edit's
rebuild, `create_room()`), `settle()` the ladder with no slice (tests, `settle_now()`).

1. the shell's pieces on the main thread build the room but defer its floor arrays;
2. `RoomPlans.work()` makes them on a worker (the body's room's urgent);
3. `finish()` lays them on the main thread, then `MapWindow.finish_shell()` raises the walls and queues the props.

The room stays hidden until it is laid. With the plans' worker stalled (`RestingPool.PLAN_STALL_MSEC`), one waiting room a piece is finished on the main thread. At most
`PLANS_WAITING_MOST` = 24 rooms wait for a plan. A plan's GDScript jobs run with `RoomPlans.lane` held (godot#124010).
A bridge deck's carve (`DeckJob`) runs outside the lane, so that a 100 ms carve holds up no plan's jobs; `DeckJob.warm()` runs its
code once on the main thread first. The warm-up has no UV2, bone or custom arrays, because no model that reaches `DeckJob` has
them: their files hold position, normal and one UV, and their imports make no UV2 (`meshes/light_baking=1`). A bridge model
with such arrays needs them in `DeckJob.warm()` too.
With "fast rooms" (on by default) up to 2 plan workers run
(`INDEMMA_PLAN_WORKERS` or `--plan-workers`, 1 to 3).

**Ways ahead of their piece.** A room's ways are their own pieces, one or two a way. The first plans a way on the main thread
(`GroundWayPlan`, `RoomWayPlan`), the ladder sends its shape to a worker (`WayDraft`, `GroundWayBuilder.shaped()`,
`RoomWayPlan.shaped()`), and a later piece hangs it. A room that waits for a way is passed over and the next one is built;
it is placed only once its last way hangs. A way still out after `RestingPool.PLAN_STALL_MSEC`, or one that comes back with no
shape, is shaped in place by the room's next piece. A build at once (`build_now()`, `settle()`) shapes the way in place, and so does every
build under the headless display, whose renderer has no lock for meshes made on workers (`RoomLadder.ways_threaded`).

**Town houses ahead of their piece.** The houses a street room stands at its sides (`RoomTown.houses_ahead()`) are drafted
(`HousesAhead`, `HouseDraft`) from the moment the room is begun: laid out on a worker, their meshes made one at a time on the main
thread. The room is passed over before the piece that stands them until they are ready, `RestingPool.PLAN_STALL_MSEC` at most; a
house not ready then, and every house of a build at once, is laid in place. Only surveyed plots have a house
(`street_widths.json`, `street_plots.json`): no random house fronts stand along a town's streets (FEAT.116).

**Data ahead of the build:**

- `MapWindow.configure()` gathers the map's ceiling halls (`RoomCeiling.halls_of()`) before the first room is asked for, so that no
  covered room pays for the whole map. The kinds and the size of a hall's members are read when that hall is first asked for.
- `KitWarmer` reads every `NatureKit` piece in the background once a map is drawn. It scans the rooms pending and
  ahead for their props' files and puts them at the front of the reads. No room and no frame waits for a file
  (PERF.3): a stand-in is drawn until the model is in. It is off headless unless `INDEMMA_KIT_WARM=1`.
- `soil_near` (`RestingPool`) shares what rooms built out of sight read of their neighbours' ground, up to `SOIL_NEAR_MOST` = 4,096.
- `ZonePreload` (one per `RoomOccupants`) ranks the models of the body's zone and of the zones in reach
  (`ZONE_MODELS` = 8, `NEAR_MODELS` = 4). It hands them to `RigPool.warm()` only in quiet frames. Its seed is
  `data/mobs/zone_models.json`. It learns into `user://zone_models.json`.

## The instance surround

`InstanceSurround` stands round an instance's storey in place of the hidden world. It is built from each room's sky
(`SkyRule`): open ground from the anchor's land, rock round underground rooms, and the sea beside open water
(`SeaLevel`). The sky and sea rules are in `water-sky-weather.md`. The mesh is tiles a room across, fine near rooms
and coarse far out, with a skirt to `SKIRT` = 3,000 units.

- The gather runs on the main thread. The mesh is made on a worker through the surround's `JobQueue` (owner
  `surround`) and taken up one result a frame. A new storey moves the stamp, so a mesh for a storey left is dropped,
  never waited for.
- Where only the ways out in sight changed (`place_key()` is the same), the surround drawn stands until the new one is
  ready. One mesh is made at a time, and one made for ways no longer in sight is kept, not dropped.
  The rooms are not gathered again: `other_ways()` changes the way tiles alone. They are gathered again where the
  rooms in sight changed too (`sight_revision`) and round a wreck under the sea. The land inside the
  place does not depend on those ways: `SurroundMesh.land_key()` names it, and a land already made is used again.
- Made meshes are kept by `key_of()`, least lately used out, up to `CACHE_MOST` = 16. The cache forgets a frame's
  entry when `FrameCache` releases it.
- `prepare()` gathers ahead in the frame's stream slice (`gather_begin/some/end()`). It covers up to
  `SURROUND_AHEAD_MOST` = 3 instance storeys within 12 steps. Each is made as seen from the room it is entered by. The first `follow()` into the storey then takes it up
  as if it had stood there.

## Level 0 residency: the distant map and the land

`MapHorizon` draws every room of the level in one unshaded MultiMesh, with no distance cutoff. It keeps one batch
per frame and level. A space's batch holds its own rooms, and a space's footprint is a tile in the frame around it.
The rooms built in detail hide their instances. With Discovery on, undiscovered rooms are fogged instances, so a
discovery costs one instance write.

- **On a load**, the loader's `ground` stage makes a `GroundTable` from the baked room rows: level 0's rooms in map
  order, with rectangle, colour, kind, roads and rank. `MapHorizon.take_ground()` keeps the table while its map and
  layout version are the ones loaded. `start_batch()` then fills the batch on a
  worker (owner `level0`) to fill the MultiMesh buffer, which the main thread sets once. Beside it, the land's base
  raster (`GroundRaster.build()`, owner `ground_base`) is made from the same table. The level is kept once both are
  in, or after `GROUND_WAIT_USEC` = 1.5 s. Without a table, levels over `SPREAD_ROOMS` = 600 rooms are made over
  frames in `MAKE_CHUNK` = 32-room chunks.
- **The land's base**: `WorldTerrain` never waits for the `ground_base` job, and over `SPREAD_ROOMS` rooms never builds
  the base on the main thread while a worker can. The mask held stays drawn until the base comes; none is drawn with
  none held, or when the one held would show more than Discovery now knows. A base made for what has since changed is
  dropped and asked once more. Only `settle_ground()` waits, for tests and captures.
  On a load it is part of the start: the base is asked with the ground table, level 0 is made then if the body is not on
  it, and the `mask` stage holds the loading panel until the base is taken, for 90 s at most (then the land shows no
  rooms until it comes). A job that fails is asked again at the next change.
- **Ahead**: level 0 is made ahead while the body is elsewhere (`prefetch()`), so the first step out of an instance
  finds it made.
- `FrameMeter` (`src/runtime/ground/frame_meter.gd`) counts level-0 main-thread work a frame. `tools/perf_probe.gd` prints it (`finish_level0_*`,
  `level0_batches`, `base_jobs`).

How the land itself is drawn belongs to `ground-and-ways.md`.

## Batching

Per-room nodes stay the source of truth. What exists:

- `ShapeLibrary` (`MaterialLibrary.shapes()`): built props share one mesh per class and parameter set, keyed at
  0.1 mm.
- `PropDetail`: props no taller than `KNEE` = 0.5 and no wider than 1.0, and any piece within `PIECE`, cast no
  shadow and fade out. `DrawReach` owns how far everything is drawn: until its size on screen falls under
  `DrawReach.PIXELS` (20, 12 or 8 pixels for `near`, `normal`, `far`), with no end past `MOST` = 128 units. Set
  `INDEMMA_PROP_DETAIL=off` to keep every shadow.
- `tests/block_batch_smoke.gd` holds the invariant a block batcher must keep: every piece that should show is drawn
  exactly once through build, rest, wake, owner flip, rebuild, reveal, hide/show, retire and detach. No block batcher
  is built: `block_draws()` is 0.

## Start-up, renderers and the shader warm-up

The renderer is chosen per adapter before the engine starts. `RendererChoice` writes `user://renderer.cfg` and
restarts once. The decision record is [renderer-choice.md](../renderer-choice.md). `RenderPath.method()` says which
renderer runs, `srgb_output()` whether it is Compatibility, and `sun_gain()` gives `SUN_GAIN_RD` = 2.3 on Forward+
and Mobile. Colours are authored in sRGB and converted once (`src/shared/world/shaders/colour_space.gdshaderinc`):
Compatibility runs fragment() in sRGB and encodes each light pass, the RenderingDevice renderers work linear and encode
once; shaders ask `OUTPUT_IS_SRGB`, sky shaders the global uniform `linear_output` (set by `MapLighting`), scripts `RenderPath`.

**Investigating a failed shader warm-up (FIX.1320)**

After an interrupted start use **Open log folder** in the launcher. Keep the failed run’s
`indemma-*.log` from `user://logs` before retrying. The five most recent runs are retained.
Look for `SHADER ERROR` and the last `SHADER phase=` lines. If the process was killed abruptly,
also check the engine log `godot.log` or redirect the console to a file. The game log is written asynchronously.
Share just the relevant diagnostic lines, since other parts of a player log may contain personal data.

- `SHADER limits` gives device ceilings. Compare texture settings at startup and Apply with
  `texture_mb`, `buffer_mb` and `video_mb` from Godot, sampled at each logged step. Shared graphics
  memory can overlap process memory. Do not add these numbers together.
- `tex_declared` and `tex_used` count texture slots declared and referenced from shader entry points
  for the renderer's base shader, including arrays. They exclude engine internals and do not measure
  live bindings. Generated shaders without a matching path report unknown. Regenerate the table
  after shader edits with `python3 tools/shader_inputs.py --write-report`.
- Compare the GPU, renderer, chosen graphics features and view settings at `start` and `plan`.
  `apply` records a requested change while the old settings may still be active.
- `bind` names a requested kind as material ID or resource path, mesh format, primitive and
  skinning or blend-shape flag separated by `#`. `show` identifies the next visible piece. Its one-based index
  can differ from the bind index because batches overlap and missing pieces are skipped.
  A `wait_end` records a wait returning. Its `proof` says what ended the wait: `one_round`, `two_rounds` (every worker
  thread broke off once since a marker, `rounds` times) or `still` (no long run for 1.5 s). `worker_cpu_ms` is what all
  worker threads ran since the wait was asked for, `-1` where their clocks cannot be read (Windows, macOS). There
  `still` does not prove that the threads were still: a wait between batches ends on its two markers alone, the others
  on the markers and a timed settle. Pipeline counters cover the whole renderer. Neither
  a counter change nor a final submitted kind proves which driver task failed.
- Memory is sampled at each logged step with shader activity. Values are in MiB, with `-1` for
  missing readings. Compare resident memory (`rss_mb`), its peak, swap and available system RAM.
  A kernel OOM kill can leave no shader error at all.
- For a narrower reproduction on Forward+ or Mobile, pass `-- --warm-up=on --warm-pass=plain --warm-trace`
  to the game executable. This shows one kind at a time in the main view and adds frame timings.
  It changes the scheduling, so keep the original run for comparison.

**Forward+ and Mobile** (`ShaderWarmup`, begun in `StartupWatch.begin_warmup()` beside the loader):

- The pass shows each *kind* on a hidden stage. A kind is a material or shader on a surface format and primitive.
  The kinds are `data/render/warm_kinds.json`, written by `tools/warm_kinds.sh` from the figures, the catalogues and a
  headless walk (ADR 0271); a walk kind no walk has seen for 3 walks leaves. An owner that builds what the figures
  and catalogues do not show answers one question, `static func warm_drawn() -> Array[Dictionary]`, found by the
  census under `src/`: `{"piece": Node}` is built and read like a catalogue piece; `{"material": M, "on": [...]}`
  holds `M` on every format of the sources (`ShaderWarmup.ON_FIGURES`, `ON_KITS`, `ON_WALKED`) or shader files named
  in `on`, so an over names the narrowest source it is drawn on (the cutout names `palette.gdshader`). A piece entry
  with `"bare": true` carries no over named by source (house walls, roofs and linings; a house's door leaves are
  hovered, so they are not bare); a kind stays bare only while no other taker but the walk carries it, so a format a
  bare owner shares with an owner that is not bare, a figure or a catalogue piece keeps its overs (a walk sighting is
  no proof an over is drawn on it). A state of a figure is held by rule, not by a list: `{"look": F, "on": [...]}` names
  the function that turns a plain material into the state's (the veil), and every pass it adds is held on each format of
  `on`; a piece entry with `"worn": true` hangs on a figure (`BodyProps`, `WeaponProps`) and takes every look and over
  of `ON_FIGURES`. `tests/figure_states_smoke.gd` calls every `set_*` of a figure and its parts and fails on a kind not
  held. A sky or fog shader is declared `{"shader": path, "warmed": how}`; a canvas_item
  shader needs no owner: `WarmFirst`, added in `begin()` at PUMP before the first kind, draws every one
  `ShaderCatalogue` finds once, 2x2 in the root canvas under the loading panel (on Compatibility the warm-up does not
  run, so it compiles at its first draw as every shader does there). On Mobile `WarmFirst` also draws two 2x2 views
  with a camera that sees nothing, one at render scale 0.5 and one at 1.0, so both sticky post-pass bits are set before
  the first kind and a later glow, scale or screen-reading switch does not recompile every surface (PERF.18). An entry may carry
  `"needs"` (heavy, setting, `device`: drawn only through a RenderingDevice, left out on OpenGL); the census writes it
  as the material's needs row and regenerates the owners' rows whole, so a need an owner withdraws leaves the table. A heavy kind compiles last and alone; a kind whose setting is
  off is left out (ADR 0419): `FeatureGroups.CHOICES` maps the water, atmosphere and terrain lighting words to
  features, so a start compiles the one land it draws (map or natural, PERF.190). An entry that holds
  nothing, or needs that differ between owners, fails `tests/warm_kinds_smoke.gd` (PERF.126). Nothing per machine is read or written:
  a kind drawn but not held is one log line ("drawn but not held") and the `unheld_kinds` tally of the long-frame log
  (PERF.126). Every spatial shader is a file, so every kind can be named; every `.gdshader` under `src/`
  (`ShaderCatalogue`) is held on a format, declared or a canvas_item one, else the test fails. A piece made only to compile is bound
  faded on Forward+ and opaque after its first shown frame (`WarmMaterials.compile_only()`), so both the alpha and the
  opaque lists ask for their pipelines. The pass waits for
  the worker threads to go idle, then shows the batch.
- Every drawn kind whose feature is on holds the load, the twins included, on every scope and preset, Minimum too
  (`pick()`, ADR 0419). LET ME IN lets the player in early; the rest compile in the background after the view.
- A pass gone through uncapped writes a stamp (`user://warm_up_stamp.json`, by device: Godot, build and shipped kinds,
  the text of every shipped shader and include with the project settings that enter generated code
  (`ShaderCatalogue.scan().digest`), the features compiled, device, view settings, shader cache files, pipeline cache size).
  A start whose stamp matches (`warm_by()`) holds nothing: every kind goes to the tail and the world is built at once
  (ADR 0242). In that tail on Vulkan Mobile and Forward+, tested layouts with the same shader inputs share the first
  available draw (WarmMaterials.replay). The same grouping applies to unchanged kinds after an update. Recovery
  from an interrupted pass keeps each noted kind. Cold passes and proof records still use individual kinds.
  Trusted Vulkan replay requests one initial viewport update, one for each reveal frame and another when
  Forward+ restores opacity. The viewport can stay idle during pacing and cache checks. The device counter
  includes other work, surface and specialization requests, and cache hits. It cannot count source misses.
  The text is read and hashed on a worker thread at every start; until it is known the start holds
  (`Stage.JUDGE`). A changed shader text or a feature not compiled yet makes the start hold like a first one. A tail that
  grows the shader cache takes the stamp away and writes a true one once its pipelines are saved, so the next start is
  warm; a tail that compiled nothing leaves the stamp as it is (PERF.18). Online Play waits through `MapContext.world_ready()`, which asks `not holds_play()` (ADR 0209 item 3);
  offline never waits. Two copies of the game running at once share the pipeline cache and the stamp, and a false warm start is then possible.
- For now the connection to MUME itself waits for the shaders (ADR 0539, PERF.18). `StartupWatch.holds_link()` decides:
  `ShaderWarmup.holds_play()`, and before the load has begun whether a pass is going to come. A start proven warm, the
  warm-up off, a pass that ended or gave up, and a session in which a character has been in the game do not hold.
  `SessionController.open_link()` is the one place that asks; it remembers the connect and `watch_held_connect()` makes
  it (`tests/link_waits_smoke.gd`).
  The gate never holds offline play, but the start window opens its Play buttons only once loading and compiling are done.
- `wanted()`: never headless or on Compatibility. `--warm-up=on|off` wins for that run, then the launcher's
  Shader warm-up row (on by default). Nothing else turns it off (ADR 0536).
- An Intel adapter defaults to `--warm-hold=hidden`, other adapters to the `blind` hold. Other flags: `--warm-pass`,
  `--warm-free-view`, `--pipeline-cache-chunk`, `--warm-record`.
- The engine writes the whole pipeline cache file each time the cache has grown by
  `rendering_device/pipeline_cache/save_chunk_size_mb`, several hundred MB on one write (PERF.225). On every adapter the
  chunk is 64 MB while the world is held (`PipelineCacheSeal.HOLD_MB`; `--pipeline-cache-chunk` overrides it), never reached once
  the world has been shown (the flag has no effect in play), and small only for the one call with which `PipelineCacheSeal` asks for a save: after a held
  pass, before the world is shown, and at the quit when pipelines were asked for since the last confirmed save. A pass that
  showed nothing made no pipeline, so no save is asked for before the world is shown. LET ME IN
  before that save has begun leaves it to the quit. With no pass or hold the chunk goes out of reach as the view opens.
- Whether a save was queued is read from `WorkerThreadPool`'s task numbers, an internal of Godot 4.7.2: the seal takes a
  number before and after its ask. Consecutive numbers: the engine queued no save, so the file already holds everything and
  the wait ends at once. One between: that task is the save, done when the task is, whole or failed. Anything else, or a
  save that may already be running (the chunk in reach, or an earlier save not done): the file is watched for up to 10 s of
  quiet. A crash or a kill in play loses the pipelines made since the world was shown, and a stamp a tail or a warm start
  still owes.
- The twins (see-through and faded copies that play swaps onto standing pieces, and kept materials on guessed
  formats) are drawn kinds like the rest and compile before entry (ADR 0419).
- The pass is a stage of the start record (`StartLadder`, docs/renderer-choice.md, "The start ladder"): a start that
  died in it is tried once more, then on safer graphics, always with the warm-up on.
- What opens play: the set through, then the first view's rooms standing (`drawn_whole()`), the near land's place tiles in
  (`LandPlace.settled()`) and the pipelines through. Every start not proven warm by its stamp holds its first view.
  No clock ends a wait while anything compiles (ADR 0536). `CompileStall.hung()` alone gives up, for the set, the view and the land:
  no worker thread in a long run (`WorkerClock.working()`), no pipeline asked for and no room built (the set's wait: no
  marker or round through), for `MOST_MS` = 300 s counted at most 1 s a look; `UNREAD_MOST_MS` = 30 min where the
  threads' clocks cannot be read (off Linux). Time while the window is not drawn (minimised, or the render loop off:
  `CompileStall.window_draws()`) never counts, and the world is not opened in it; when drawing comes back
  the count goes on, a gap between two looks adding at most 1 s. Headless always counts as drawing. The pass itself goes
  on behind such a window: where it needs a drawn frame and none came, it draws one that is not presented
  (`CompileStall.draw_hidden()`, never measured by `UnseenWindow`). A kind counts as shown, for the progress, the note and
  the stamp, only after a frame drawn with it visible (`CompileStall.frames_drawn()`, or such a hidden one). A wait given up logs "gave up" and the kinds waited for,
  and no stamp is written. From 10 s on the loading line says what is waited for, or that nothing moves.
- A quit (`keeps_compiled()`): the save is asked for as soon as the window is minimised, so it runs beside the other
  closing work, and is waited for at most `LEAVE_WAIT_MS` = 10 s in all; only a save under way then is let finish, at most
  `LEAVE_MOST_MS` = 30 s. In the pass the pass stops, no stamp is written, and the next start goes on from the caches. A pipeline still compiling
  at that moment is lost. A crash or a kill keeps only what the engine saved by itself, every 64 MB, which a small cache never reaches.
- The stamp also names, for every kind, what it was compiled from (`proven`: the kind and a hash of its shader's text with
  includes and the code settings; a standard material or a node has the settings' hash alone). A start whose stamp does not
  match only for another game version, warm list or shader text sends the kinds with an unchanged hash to the tail, as a
  note's sealed kinds go, and holds for the changed and new ones (PERF.226). Another engine, device or view setting, a
  lighting group switched since, another `ShaderWarmup.RECIPE` (raise it by hand when the pass, target, instancing or the way
  a kind is drawn changes), a missing or shrunk pipeline cache or a shrunk shader cache hold for every kind. A shader
  compiled after the view on such a start is logged and leaves no stamp. A matching stamp without the list gets it once the
  kinds are drawn.
- A start cut short leaves a note (`WarmNote`, `user://warm_up_stamp_note.json`, written on the IO thread by a rename):
  after each batch whose wait went through, its kinds, under the fields of the stamp. A batch given up is not noted.
  A noted kind is `waiting` until its pipelines are proven to be in the engine's saved cache (two saves seen after the
  batch, or the save at the quit), then `sealed`. The next start with matching fields (`stamp_reason()`) sends the
  sealed kinds to the tail and holds for all others; other fields or an unreadable note hold for every kind. The stamp
  replaces the note. A pipeline cache file shorter than its own header says counts as missing: the engine discards it.
- A pass is cold with neither a
  stamp for its device nor a note that seals every kind, or where the shader cache gained a file during the set; a pipeline's time is no verdict.
- Compiles in play (`render.play_compiles`): `ShaderWarmup.count_play()` and `WarmPlayCount` start when the first view
  is shown and read the engine's counters every frame. They start with the warm-up skipped too (`--warm-up=off`, the
  setting): nothing was compiled ahead, so what play compiles counts. Without a RenderingDevice
  (Compatibility, headless) there are no such counters and nothing starts. A DRAW compile is always an escape; a SURFACE one is an escape
  outside the warm-up's pass, and in the frames where the player already sees the world and the pass only closes or
  reveals it step by step (`ShaderWarmup.warming()`); in a frame longer than `FrameBudget.long_frame_usec()` it is a freeze, else a warn.
  CANVAS, MESH and SPECIALIZATION compiles are counted (tallies `play_canvas`, `play_mesh`,
  `play_specialization`) but are never an escape in play. The tour prints one `TOUR_WARM` line
  at its end (`draw`, `draw_long`, `draw_ms`, `surface`, `surface_long`, `surface_ms`, `canvas`,
  `running`, `unheld`; `*_ms` is the longest frame with such a compile); `tools/perf_tour.py add`
  refuses a run with a DRAW compile, with `surface_long` or `unheld` under `--caches=warm`, and a GPU tour on Forward+
  or Mobile whose counter never ran ("unmeasured"); on Compatibility or headless it only says so.
- Why a SURFACE compile came in play: `tools/perf_tour.sh --rises` (`tools/lib/surface_rises.gd`; it runs in the tour
  only and writes no table row, because its looks lengthen frames).
  - The walk begins only once the warm-up, the pipeline cache's save after it and the start are over; `RISES_START`
    says so (`ended`, `kinds`, `capped`, `settled_ms`). The tour uses the same
    `CompileStall` rule on the same marks: red once nothing moves for 300 s (30 min where the threads' clocks cannot be
    read). The shell's timeout is longer than that plus the walk (`--rises` 3600 s, `--every-place` 6000 s), so the
    "still waiting for" message prints before the run is killed. A skipped warm-up is not waited for.
  - Before each draw it reads the pieces added since the last one. When the counter rises it looks over the whole tree,
    prints a `SURFACE_RISE` line with the kinds the warm-up lacks and their scripts, and tells them to the owner of
    "drawn but not held".
  - The cause is `added` (a piece came complete with such a kind), `late` (a standing piece got one after it was
    added), `both`, or `other` (no such kind: a held kind asked for another pipeline, or a piece `kinds_of()` cannot
    read). A cause is a suspect found by kinds and timing, not something the engine says.
  - `SURFACE_QUIET` is a frame whose added pieces brought such a kind without a SURFACE rise: a mesh made from surfaces
    asks for its pipelines at creation, which the engine counts as MESH (`mesh`, from the frame before to the next).
  - Each line judges the frame `frame`, `frame_ms` long. `after_look=1`: that frame held a look over the tree, so its
    length says nothing of a compile. `look_ms` is all the tool's own time in it.
  - `TOUR_WARM` then also carries `rise_` words: frames by cause (`added`, `late`, `both`, `other`), `quiet`, `with_new`
    and `without_new` (rises with or without any new piece), pipelines `before` the walk, `mesh` pipelines in it, and
    `look_ms` over the run.
- Proof that no SURFACE or DRAW pipeline is compiled in play anywhere the game draws differently (PERF.18, the user,
  2026-12-23): `tools/perf_tour.sh --mode=gpu --cold --every-place` (`--cold` for the cold start, without it the warm one).
  It runs `--rises` over the legs of `tools/perf_tour.json` marked `proof` (about 40 short walks after a jump, one kind of
  place each: terrains, floors, kits, bridges, waters, caves and mines, instances and miniatures, ruins, wall paintings,
  weather, fog, hours, view modes, crowds), with the `states` of a leg (capture console lines: `#hour`, `#weather SKY FOG
  DARKNESS`, `#season`, `#cam`, `#mobs theory`) applied one after the other and the `reset` lines after it. Its shorter
  times are the `proof` row. A leg's `kinds` name what the place stands for in the result.
  - Exit 1 on any `surface` or `draw` in `TOUR_WARM`, any kind drawn but not held, a counter that never ran, a start that
    never ended or a run that is not GPU; on a count of finished `PROOF_LEG` lines that differs from the proof legs of
    `perf_tour.json` (the missing legs are named), on `PROOF_FAIL` (a leg with no room, a body that never arrived, a leg not
    built in time or that gave no answer within its cap, a walk that never left its room, a refused or unmet
    `TOUR_STATE`), on a missing total line (the finished legs are still reported), on no held kind counted, and on a
    GDScript error in the log. A leg has 60 s to arrive. After a leg with a changed hour,
    sky or weather the clock is live again and the weather preview is off (`#live`). `--legs` with `--every-place` is
    refused.
  - The result lists each compile (`SURFACE_RISE`/`DRAW_RISE`: `place=LEG:ROOM`, the kinds and scripts, the cause; a rise
    before the first leg is labelled `between_start_and_first_leg`), each leg with the held kinds it saw first
    (`PROOF_LEG`), and the held kinds no leg saw (`PROOF_UNREACHED`, by shader): not red. A kind is seen when a node
    bearing it is visible in the tree, has something to draw, is on a layer and in a range the camera draws and is
    inside its view; a kind seen at the start is not
    credited to a later leg. It also prints the mesh, canvas and specialization rises by place (`OTHER_RISE`, not red) and
    the classes it cannot prove: spells, fights and body shells (`fx_*`, `cast_ring`, `body_shell`), the mouse's hover rim,
    the 3D previews of the character, roster and equipment doll windows, the world terrain bake, stand-ins, UI and canvas
    items, the player figure and equipment, corpses and items, open doors, secret ways, moons and stars, the device-only
    shaders. Model files read late and places that did not settle are printed as notes, not red, in this proof. The
    last line says for how many of the held kinds a green result speaks.
  - About 12 to 15 minutes on the laptop with warm caches after the start (arrive median 7.5 s and 90th percentile 20 s on the
    ThinkPad's laptop-preset rows of docs/perf/tour-results.md, settle 1.5 s, plus the jump's walk and a 3 s stay: 15 to 20 s a leg
    over 38 legs, plus the state steps); a cold start adds the warm-up, as long as it compiles (a hang ends it after `CompileStall.MOST_MS`).

**Compatibility** keeps `MapLighting.warm_up()`: pieces drawn in the load's frames, capped at `WARM_CAP_MS` = 20 s.
It is needed because GL builds a program per light and fog combination. For the same reason `MapLighting` never
hides a light it needs for that (`IDLE_ENERGY`) and keeps fog on at zero density.

`StartupMonitor.follow_graphics()` counts pipelines on Forward+ and Mobile ("Compiling shaders · N so far"). The step
ends after `QUIET_MS` = 1.5 s with none, or is capped at 5 minutes.

### Render scale and Dynamic resolution

- Only the root viewport's 3D is drawn at a share of the window and scaled up; the HUD, its text and every
  SubViewport (the minimap's cache, the profile portrait, the figure stage, the warm-ups' views) stay at full size,
  but for `WarmFirst`'s Mobile view at 0.5, which draws once at the start to set the separate post pass's bit.
- Godot 4.7.2 has FSR 1 on Forward+ only: below 100 % Forward+ scales with FSR, Mobile and Compatibility bilinear (asked
  for on Mobile, FSR warns "FSR1 3D scaling is only available when using the Forward+ renderer" and draws bilinear;
  the user saw it, 2026-10-09). At 100 % the mode is bilinear (nothing is scaled).
- The setting (Graphics > Render scale, `[rendering] scaling_3d/scale` in `user://renderer.cfg`) defaults to 70 % on an
  integrated GPU or a CPU device and 100 % elsewhere (the user, 2026-11-20, after the laptop's pictures at 1.0 and 0.7:
  Bree 34 -> 18 ms of GPU); a start's own default is marked `[indemma] auto_render_scale` and decided again on other
  hardware, a share chosen or written by hand is kept. `--render-scale=S` after `--` wins for one run.
- One owner sets the share and its mode: `RenderScale` (src/runtime/render/render_scale.gd, facts.json `render.scale`,
  ADR 0270). The setting is its ceiling. Graphics > Dynamic resolution (`[indemma] dynamic_scale`, off as shipped,
  `--dynamic-scale=on|off` for one run) lets it lower the share a step of the menu's shares (floor 50 %) while the
  main view's GPU time is over the frame's budget, and raise it again, one drawn frame one sample.
- The share drawn is the `scale` field of each frames.jsonl line; the tour (`tools/perf_tour.sh --dynamic=on|off`)
  reports `scale_median`, `scale_changes` and `stay_changes` a leg. The warm stamp reads neither the share nor the mode.
- At the start the renderer's restart notice is said three times (on the command line, in the notice line and in the
  middle of the screen long enough to read), since a window that closed by itself at the first start was taken for a
  crash (the user, release build, 2026-10-01).

## Contracts

1. `BakedMapLoad.open_map()` runs on the loader thread and touches no Node. Only `commit()` runs on the main thread.
2. A worker job reads only data bound to it. Results are taken up on the main thread, and stale stamps are dropped
   (`JobQueue`). The first job of a work key runs alone (godot#124010; `tests/job_queue_smoke.gd`).
3. A step builds only the room stepped into. Everything else waits for later frames under `FrameBudget`
   (`MapWindow.refresh()`, `stream()`; `tests/long_frames_smoke.gd`, `tests/reach_preload_smoke.gd`).
4. A frame shown from the cache draws what a window built afresh at the same room draws
   (`MapWindowDigest.frame_digest()`; `tests/instance_cache_smoke.gd`).
5. Pinned frames are never evicted. Eviction frees at most `FREE_MOST` nodes a frame (`FrameCache.trim()`,
   `MapWindow.free_evicted()`; `tests/frame_cache_smoke.gd`, `tests/long_frames_smoke.gd`).
6. The room budget is one total for the window, the rooms at rest, the reach and the cache (`FrameCache.reserve()`,
   `add_room()`; `MemoryBudget`).
7. A room built in steps equals the room built at once, whole (`RoomPlans`; `tools/room_fingerprint.gd` in
   `tests/reach_preload_smoke.gd`).
8. Level 0 built incrementally, on a worker or on the main thread, gives the same bytes as a fresh build
   (`tests/ground_model_smoke.gd`, `tests/ground_build_smoke.gd`). The fixture map's digests are frozen in
   `tests/ground_model_fixture_smoke.gd`.
9. Every piece that should show is drawn once, never twice (`tests/block_batch_smoke.gd`).

## Budgets the tests enforce

| Test (tier) | Holds |
|---|---|
| `long_frames_smoke` (nightly) | no frame of a walk through Bree and Fornost over 250 ms of main-thread time; median step frame ≤ 50 ms; room budget 400 |
| `tools/perf_quick.sh`, `tools/perf_tour.sh` | measure frame costs on repeatable routes. `instance_cache_smoke` checks reuse on return |
| `reach_preload_smoke` (nightly, serial) | the step's own time under 16 ms median and 8 ms fastest; a standing fill under 40 ms a room, no fill frame over 100 ms |
| `instance_surround_smoke` (fast, serial) | the surround's build times |
| `frame_budget_smoke` (fast) | the stream slice (one sum, target less base held time, floor and cap) and the long-frame log |
| `startup_monitor_smoke` (nightly) | stage weighting, `QUIET_MS`, cold at `COLD_MS_EACH` |

Timing checks skip with "SKIPPED: machine busy" (`test_support.timing_check()`).

## How to verify

- Fast tier (`tools/quick_gate.sh` picks these by change; the verifier runs them at every head of main):
  `frame_cache_smoke`, `frame_budget_smoke`, `job_queue_smoke` (serial), `instance_surround_smoke` (serial),
  `ground_model_fixture_smoke`, `renderer_choice_smoke`, `render_scale_smoke`, `block_batch_smoke`,
  `warmup_default_smoke`, `zone_models_smoke`.
- Map tier: `instance_cache_smoke` (serial, timeout 900), `ground_build_smoke`, `road_facts_smoke`,
  `shader_warmup_smoke`, `map_smoke`.
- Nightly: `ground_model_smoke`, `long_frames_smoke`, `reach_preload_smoke`, `startup_monitor_smoke`,
  `parse_stress_smoke`, `instance_cache_smoke@full`.
- Numbers, not tests: `./run.sh --headless --script tools/perf_probe.gd -- --map=<map> [--load] [--room=ID]`, and
  `tools/reach_probe.gd`, `tools/crossing_probe.gd`, `tools/long_frames_probe.gd`.

## Switches

| Switch | Effect |
|---|---|
| `INDEMMA_REACH=off` | no reach preload |
| `INDEMMA_FAST_ROOMS=0`, `--no-fast-rooms` | tile arrays unpacked in GDScript, one plan worker |
| `INDEMMA_PLAN_WORKERS`, `--plan-workers=N` | plan workers, 1 to 3 |
| `INDEMMA_KIT_WARM=0\|1` | kit file warming |
| `INDEMMA_ROOM_BUDGET_GB`, `--room-budget-gb`, `--cache-ram=`, `--cache-max=` | the memory budget |
| `INDEMMA_PROP_DETAIL=off` | every prop piece casts a shadow |
| `--render-scale=S`, `--dynamic-scale=on\|off` | the render scale and Dynamic resolution, for one run |
| `--warm-up=on\|off`, `--warm-hold=`, `--warm-pass=`, `--pipeline-cache-chunk=` | the shader warm-up |

Intel adapters using Mobile with the hidden background pass wait two rounds between light cold batches (ADR 0576).
Each round posts fresh high and low priority markers and checks that every worker broke off. Unreadable worker clocks
keep the previous fallback. Heavy batches, binding, the last batch, opening and the cold tail keep their full waits.
Only a full wait releases pending kinds for a restart note.

## History

`git show docs-archive-d6:docs/map-loader.md`, `…:docs/instance-cache-design.md`,
`…:docs/level0-resident-design.md`, `…:docs/reach-preload-design.md`, `…:docs/batching-design.md`,
`…:docs/performance.md`, `…:docs/startup-and-warmup-design.md`, `…:docs/warmup-intel.md`,
`…:docs/forwardplus-switch-design.md`.
