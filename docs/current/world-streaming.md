---
status: current
checked: 2026-10-30
---
# World streaming

How the map gets from MMapper's XML to rooms on screen, and how that stays smooth while the body moves. The map
is laid out once on a loader thread. The window then keeps the rooms round the body built in detail, keeps frames it
has left built and hidden, and builds ahead what the body can reach. The distant map and the land draw the rest.

## File map

| Path | Role |
|---|---|
| `src/runtime/app/startup_watch.gd` | `StartupWatch`: `begin_load()` starts the loader thread, `finish_load()` takes the result up on the main thread, `watch_startup()` follows the settling steps |
| `src/shared/map/layout_pipeline.gd` | `LayoutPipeline`: `load()` and `relayout()` on any thread, `commit()` on the main thread, `Options`, `LayoutResult` |
| `src/shared/core/startup_monitor.gd`, `src/runtime/hud/loading_panel.gd` | the load's stages, their typical times and the `user://logs/startup.jsonl` log; the panel that shows them |
| `src/runtime/world/map_window.gd` | `MapWindow`: the rooms built in detail, the stream per frame, the frame cache, the rooms at rest, the reach preload |
| `src/runtime/core/frame_budget.gd` | `FrameBudget`: one budget a frame for streaming work; the long-frame log `user://logs/frames.jsonl` |
| `src/runtime/core/job_queue.gd` | `JobQueue`: worker jobs with owner stamps, taken up on the main thread; the first-run guard for godot#124010 |
| `src/runtime/world/frame_cache.gd` | `FrameCache`: frames and storeys put away, built and hidden; eviction, pins, freeing a few nodes a frame |
| `src/runtime/world/frame_diff.gd` | `FrameDiff.changed_frames()`: which kept frames a relayout or an overlay change invalidates |
| `src/runtime/world/memory_budget.gd` | `MemoryBudget`: how many rooms may stay built beyond need, from RAM, settings and environment |
| `src/runtime/map/reach.gd` | `Reach`: the rooms the body can be in within X seconds of spammed moves, searched in slices |
| `src/runtime/session/move_queue.gd` | `MoveQueue`: moves sent to MUME and not yet answered, the line the reach raises |
| `src/runtime/rooms/room_plans.gd` | `RoomPlans`: a room built in steps, its band bodies and floor arrays made on a worker |
| `src/runtime/rooms/room_phases.gd`, `src/shared/core/build_clock.gd` | timing marks inside a room's build, for the probes |
| `src/shared/map/room_data_cache.gd` | `RoomDataCache`: a memo of the map accessors a room build reads most, one per layout |
| `src/runtime/world/kit_warmer.gd` | `KitWarmer`: the kits' model files read in the background before the rooms that stand them |
| `src/runtime/world/zone_preload.gd`, `src/runtime/session/zone_models.gd` | the models of the zones in reach made ready before their figures come |
| `src/runtime/world/instance_surround.gd` | `InstanceSurround`: ground, rock or sea round an instance's rooms; its mesh made on a worker and kept |
| `src/runtime/world/map_horizon.gd` | `MapHorizon`: the distant map, one MultiMesh of every room of the level; level 0 made from a table on a worker |
| `src/shared/ground/ground_model.gd`, `ground_raster.gd`, `ground_takeup.gd`, `ground_diff.gd`, `road_facts.gd`, `secret_ways.gd`, `ground_jobs.gd` | level 0's ground as data: the table, the base raster, the jobs and their take-up, the diff of a relayout |
| `src/runtime/world/world_terrain.gd`, `ground_textures.gd`, `ground_discovery.gd` | the land node, its textures, and the incremental paths for discoveries and relayouts |
| `src/shared/map/world_surface.gd`, `src/runtime/map/land_paint.gd` | the bake's outputs read on the loader thread (see "The bake's outputs at runtime") |
| `src/runtime/render/shader_warmup.gd` | `ShaderWarmup`: the Forward+ and Mobile warm-up, its detector of kinds drawn but not held, and its sentinel |
| `src/runtime/render/shape_library.gd`, `src/runtime/rooms/prop_detail.gd` | shared prop meshes; which prop pieces cast shadows and how far they are drawn |
| `src/runtime/render/renderer_choice.gd`, `src/runtime/render/render_path.gd` | the renderer chosen per adapter, the frame cap and render scale; which renderer runs and the sun's gain |
| `data/render/warm_kinds.json`, `tools/warm_kinds.sh`, `tools/warm_kinds_census.gd` | the warm-up's held set, generated (ADR 0271) |
| `user://renderer.cfg` | the project-settings override: renderer, frame cap, scale, memory settings |
| `tools/perf_probe.gd`, `crossing_probe.gd`, `reach_probe.gd`, `long_frames_probe.gd`, `batch_probe.gd`, `bake_probe.gd`, `pipeline_probe.gd`, `thread_bench.gd`, `export_bench.sh`, `export_runner.gd` | probes that print the numbers; none is a test |
| `tools/room_fingerprint.gd`, `tools/batch_captures.sh`, `tools/capture_diff.py` | a room's whole build as text; batching on and off as captures, and their diff |

## Loading a map

`run.sh` passes `--map=` from `map.conf` (or `MUME_MAP`). Without it `MapExplorer` reads the last map from
`user://map-loader.json`, then falls back to `~/data/arda.xml`. The overlay defaults to `data/world_overlay.json`
(`OverlaySchema.GAME_OVERLAY`), read from `res://`.

`StartupWatch.begin_load()` builds `LayoutPipeline.Options` on the main thread and runs `LayoutPipeline.load()` on a
`Thread`. The stages, in order, each reported to `StartupMonitor` with its id:

| Stage id | What | `LayoutResult.timings` key |
|---|---|---|
| `map` | `MapCatalogue.load_xml()`, in chunks on the pool with `Options.parallel` | `parse_ms` |
| `overlay` | `OverlayIO.load_files()` over `OverlayIO.stack()`: the shipped layers, then the file edited | `overlay_ms` |
| `land` | `WorldSurface.load_file()`, read beside the map on the pool; kept for the next map in the run | `land_ms` |
| `place` | bridge decks (`find_decks()`), rooms stood on the land where the surface fits the map | `place_ms` |
| `spaces`, `elevation`, `water`, `edits` | local spaces (`SpaceRules.for_load()`), raised rooms (`MapElevation`), water flow, the hand's changes checked | `spaces_ms`, `elevation_ms`, `water_ms`, `edits_ms` |
| `ground` | `Options.ground_prep` = `GroundModel.prepare`: level 0's table and the roads' offsets | `ground_ms` |
| `seat` | `Storeys.prepare_vertical()` where `Options.prepare_vertical` (off with Discovery mode) | `seat_ms` |

`finish_load()` runs on the main thread when the loader returns. It configures Discovery, calls
`LayoutPipeline.commit()`, and makes a new `MapWindow`. Then it hands `laid.ground` to `MapHorizon.take_ground()`
and calls `window.configure()`. It builds the horizon (meshes on a worker) and configures `WorldTerrain` with the
surface (only where `surface.fits(catalogue)`). Last it calls `navigator.confirm_room(first, true)`. Then the
settling stages run over frames: `rooms`, `distant`, `mask`, `graphics`, `horizon` and `renderer`. Each start and
end is a line in `user://logs/startup.jsonl`, which keeps 200 runs and holds a final `settled` line.

A relayout uses the same pipeline. `OverlayDocument` (an overlay reloaded from disk, or loaded in place) and the
geometry editor run `LayoutPipeline.relayout()` on a worker, then `commit()` on the main thread. Then
`WorldTerrain.take_relayout()` and `MapWindow.reload_visuals(..., window.relayout_frames())` run. A failed load or
relayout leaves the world drawn before it in place.

## The bake's outputs at runtime

The world bake writes `data/world`. The bake itself is in `bake-pipeline.md`. Its large outputs are the **world pack**.
That pack is not in git: `tools/store.sh pull` puts the version named in `data/store.json` in place
(`docs/setup.md`, "The packs"). `world.json`, `bake.json` and the hand files stay in git. Every runtime reader keeps
`res://data/world/...`: the shipped layers are coupled to the build.

| File | Read by | When |
|---|---|---|
| `world.json` | `WorldSurface.load_file()` | loader thread, once a run; it names every file below |
| `height.bin`, `height_fine.bin` (optional), `classes.bin`, `ground.bin`, `cuts.bin`, `ledges.json`, `massifs.json` | `WorldSurface` | the same read |
| `surface.json`, `surface_mask.bin` | `WorldSurface` (plates, ownership) | the same read |
| `water.json`, `water.bin` | `WorldSurface` (reaches, runs), `WaterReaches`, `WaterFlow` | the same read |
| `sea_mask.bin`, `sea_mask.json` | `WorldSurface.load_sea_mask()` | the same read; ignored if its `classes_sha256` does not match `classes.bin` |
| `heights.json` | `WorldSurface`, `HeightStory` | the same read |
| `paint.bin`, `paint_classes.bin`, `paint_ways.bin` | `LandPaint.take()` | when the land is configured |
| `exits.json`, `features.json.gz`, `rule_settings.json` | `ExitDatabase`, `FeatureLayer`, `RuleSettings` | on their first use |

Without the files the surface is not loaded ("no land: …"); for a map it does not fit (`WorldSurface.fits()`) it is
loaded but unused. Either way the rooms stay flat.

## The window

`MapWindow` draws one frame (the world, or the local space the body is in) and one storey range. It holds:

- **The rooms drawn** (`window_rooms()`): every room of the frame whose rectangle meets the square `radius` = 8 cells
  (128 units) round the body, nearest first. It takes at most `limit` = 289 and never a deathtrap. The storeys run
  from `floor_storey()` up to the body's. In first person the reach is `EYES_REACH` = 5 cells in the open and
  `EYES_REACH_INSIDE` = 2 under a roof or rock. An instance's storey of up to `WHOLE_STOREY_MOST` = 320 rooms is
  built whole (`storey_reach()`).
- **The rooms at rest** (`resting`): rooms built and hidden that left the window or were built ahead. `wake()` takes
  them back unchanged. They hold while the map, overlay, layout version, origin, frame and Discovery revision hold
  (`check_resting()`).
- **The spaces' roots**: those the window stands for (`space_roots`), and those at rest or built ahead
  (`resting_spaces`, `spaces_ahead`).
- **The rooms retiring**, freed `RETIRE_PER_FRAME` = 3 a frame.

A step (`refresh(id)`) builds the room stepped into at once and nothing else in that frame. `stream()` in
`_process()` does the rest under `FrameBudget`. The budget's mode is `step` (3 ms), `filling` (12 ms, after a load, a
frame switch, a storey change, a relocation, or while the distant level is made) or `rest` (6 ms). The owners take
from the budget in this order:

1. the body's room;
2. the window's fill;
3. the lids (`sync_dirty_roofs()`);
4. the distant map's level (`make_distant()`, at least `DISTANT_FLOOR_USEC` = 2 ms a filling frame);
5. level 0 made ahead (`prefetch`).

One room a frame always goes on while rooms wait (`room_due()` and its grades). A piece starts only while the budget
left is at least what such a piece has cost lately (`_room_cost_high`, `_step_cost`). At rest no more than
`REST_ROOMS` = 2 rooms built at once are started, or `REST_ROOMS_IN_STEPS` = 6 built in steps. Above 30 rooms waiting,
the window emits `building_place` and `place_built` ("Building Bree: 142 rooms…").

`FrameBudget` writes a long frame as one JSON line to `user://logs/frames.jsonl`. A frame is long when its work is
over `LONG_FRAME_USEC` = 25 ms, or the whole frame is over that (or the paced frame plus 8 ms). Scopes
(`open()`/`close()`, static `begin()`/`end()`) name main-thread work outside the budget, so a long frame names its
owner.

## The frame cache

Nothing is freed when the window switches frame or storey. `switch_frame()` calls `put_away()`: `hide_frame()` hides
the frame drawn and gives it to `FrameCache.put()` under `key(frame, storey)` with a stamp. The entry wanted is taken
and shown (`show_frame()`), or the window fills as usual. An entry holds a `FrameState` (`src/runtime/world/frame_state.gd`):
the dictionaries `views`, `resting`, `roofs`, `space_roots` and `masses` of nodes that stay children of the window, with the
sets still to look at (`stale`, `stale_roofs`, `owners_dirty`, `roofs_dirty`), the faded rooms and `ahead`. The window and
each subsystem `stash(state)` their own when the frame is put away and `restore(state)` them when it is shown;
`tests/frame_state_smoke.gd` holds every field to the round trip. `InstanceSurround.forget()` follows
`FrameCache.released`.

- **The stamp.** Another map or origin drops everything. Another overlay, layout version or Discovery mode means the
  entry is not shown. Rooms found since the stamp's Discovery revision, the rooms beside them
  (`discovery_beside()`), and rooms `rebuild_rooms()` named while hidden (`mark_rooms()`) become stale. They show
  until rebuilt, nearest first. Over a quarter of the entry stale means the whole entry is rebuilt.
- **Invalidation by a relayout** (`FrameDiff.changed_frames()`, main thread, after `commit()`): a frame is named when
  a room of it changed row in `MapLayout.diff_tables()`, or its overlay record changed. A space's record names its
  frame, the frames on its way out and the spaces in it. These mean every frame (`ALL`): another stack of layers,
  `terrain`, `regions` or `areas` changed, the world's `claims`/`children`/`by_anchor` changed, a layout laid out in
  place, or more than `MOST` = 2,000 rooms.
- **Pins** (`pin_way_out()`): the frames on the way out of the room drawn, and out of `body_pin` (a ghost's body).
  Also the frame last left if it held at most `LEFT_PIN_MOST` = 160 rooms, the frames of spaces whose anchor the
  window holds (`at_hand()`), and the entry about to be shown (`hold()`).
- **Eviction** (`trim()`): nothing goes within the room budget. Over it, the cache evicts least lately put away
  first, down to `LOW_SHARE` = 85 % of the budget. Speculative entries (rooms built ahead into frames never drawn) go
  first. What is evicted goes to one list. `MapWindow.free_evicted()` frees it at `FREE_PER_SECOND` = 180 nodes a
  second: at most `FREE_MOST` = 24 a frame and `FREE_USEC` = 1.5 ms. Under the low-water mark it frees eight times as
  fast. A frame evicted and entered again is built by the fill, never at once.

## The memory budget

`MemoryBudget.read()` sets the room budget at `configure()`, and `follow_budget()` reads it again every
`REFRESH_SECONDS` = 5 s. It is the least of three amounts:

- **the ceiling**, 8 GB: `INDEMMA_ROOM_BUDGET_GB` (`run.sh --room-budget-gb=N`). It is only lowered by
  `indemma/memory/cache_max_mb` or `--cache-max=MB`;
- **the share**, half the physical RAM for the whole game: `indemma/memory/cache_ram_mb` (megabytes or `"50%"`, also in
  `user://renderer.cfg`) or `--cache-ram=`. A share in percent is the game's (ADR 0244): what the game holds beside its
  kept rooms (`ProcessMemory`, resident + swapped) comes off it, never under `FLOOR_ROOMS` rooms ("the game's share");
  a share in megabytes stays the cache's own;
- **half of what is available**, read from `/proc/meminfo` MemAvailable on Linux, counting what the kept rooms hold.

One more bound keeps the plan above the mark it reacts to: the bytes planned never exceed what the kept rooms hold plus
what is available above the low-water mark (`BY_LOW_WATER`, "low water"), so a full cache does not push the machine
under the mark and get evicted whole. It does not apply where available RAM is unknown. The game's own pages in swap over
the low-water mark count as low water too (MemAvailable does not see them; ADR 0244).

Rooms follow at `ROOM_BYTES` (1.1 MiB a room, static and video memory together). Entries follow at one per 58 rooms,
between 12 and 48. With no RAM figure (the web) the budget is `ROOMS_UNKNOWN` = 450 rooms. Under the low-water mark
(1.5 GB, or 5 % of RAM if more) everything not pinned is dropped and nothing is built ahead. No OS limit is used.

## The reach preload

With `reach_enabled` (on unless `INDEMMA_REACH=off`), the window keeps built every room the body can reach within X
seconds of spammed moves. It assumes `Reach.STEPS_PER_SECOND` = 4.

- `Reach` searches breadth first over the exits the character knows (`MapCatalogue.known_targets()`). Doors count as
  open. A way up, down or into another frame counts as a step. Deathtraps and undiscovered rooms are left out. The
  search runs in slices of `REACH_SLICE_USEC` = 0.7 ms after a step.
- X runs between `reach_seconds_least` = 3 and `reach_seconds_most` = 10. It is cut by `reach_allowance()`: half of
  what the cache's low mark leaves beside the rooms drawn and pinned. The floor is `REACH_FLOOR_ROOMS` = 200.
- Rooms of the frame drawn are built hidden into `resting`. Rooms of another frame or storey within `CROSS_STEPS` = 12
  are built into that frame's cache entry (`FrameCache.add_room()`, speculative). So are the rooms drawn on arrival
  in `ENTRY_VIEWS` = 3 nearby frames.
- Order (`plan_ahead()`): the first `CRITICAL_STEPS` = 4 steps whatever the budget, then the rest graded. Rooms
  nearer than `URGENT_STEPS` = 6 are built every frame. Rooms between that and `SLACK_STEPS` = 12 are built every
  `FORCED_GAP_MSEC`. Rooms further out wait for a frame they fit in. Moves typed ahead (`hint_moves()`, from
  `MoveQueue` through the navigator) raise the rooms along their line.
- The reach waits while the start's first view is held for the shader warm-up (`reach_waits`).

**Rooms built in steps** (`RoomPlans`, off with `INDEMMA_ROOM_PLANS=off`). Every room built out of sight, and every
room the window draws except the body's, is built this way:

1. `make_room(..., stepwise)` on the main thread builds the room but defers its band bodies and floor arrays;
2. `RoomPlans.work()` makes them on a worker;
3. `finish()` lays them on the main thread.

The room stays hidden until it is laid. A room woken before its plan comes is finished on the main thread. At most
`PLANS_WAITING_MOST` = 24 rooms wait for a plan. GDScript band bodies run with `RoomPlans.lane` held (godot#124010).
The C++ band body (`BandBodies`, "fast rooms", on by default) runs without the lane. Up to 2 plan workers run
(`INDEMMA_PLAN_WORKERS` or `--plan-workers`, 1 to 3).

**Data ahead of the build:**

- `KitWarmer` reads every `NatureKit` piece in the background once a map is drawn. It scans the rooms pending and
  ahead for their props' files. A room other than the body's waits for its files (`ready_for()`), with no time-out
  (PERF.3: a frame never waits for a file); its files go to the front of the reads, and one held past
  `HELD_WARN_MSEC` = 10 s is said once in the log. It is off headless unless `INDEMMA_KIT_WARM=1`.
- `RoomDataCache` memoises `relief_of()`, `boundary()`, `is_indoor()` and `by_cell()` for one layout. It is
  forgotten whole when the layout's counts, the overlay or the Discovery revision move, or past `MOST` = 16,384
  answers. `MapOverlay.resolve()` is deliberately not served (it keeps its own memo). It is switched by
  `INDEMMA_ROOM_DATA_CACHE` or `--room-data-cache`.
- `soil_near` shares what rooms built out of sight read of their neighbours' ground, up to `SOIL_NEAR_MOST` = 4,096.
- `ZonePreload` (one per `RoomOccupants`) ranks the models of the body's zone and of the zones in reach
  (`ZONE_MODELS` = 8, `NEAR_MODELS` = 4). It hands them to `RigPool.warm()` only in quiet frames. Its seed is
  `data/mobs/zone_models.json`. It learns into `user://zone_models.json`.

## The instance surround

`InstanceSurround` stands round an instance's storey in place of the hidden world. It is built from each room's sky
(`RoomSky`): open ground from the anchor's land, rock round underground rooms, and the sea beside open water
(`SeaLevel`). The sky and sea rules are in `water-sky-weather.md`. The mesh is tiles a room across, fine near rooms
and coarse far out, with a skirt to `SKIRT` = 3,000 units.

- The gather runs on the main thread. The mesh is made on a worker through the surround's `JobQueue` (owner
  `surround`) and taken up one result a frame. A new storey moves the stamp, so a mesh for a storey left is dropped,
  never waited for.
- Made meshes are kept by `key_of()`, least lately used out, up to `CACHE_MOST` = 16. The cache forgets a frame's
  entry when `FrameCache` releases it.
- `prepare()` gathers ahead, in slices of `SURROUND_SLICE_USEC` = 1.5 ms (`gather_begin/some/end()`). It covers up to
  `SURROUND_AHEAD_MOST` = 3 instance storeys within 12 steps. The first `follow()` into the storey then takes it up
  as if it had stood there.

## Level 0 residency: the distant map and the land

`MapHorizon` draws every room of the level in one unshaded MultiMesh, with no distance cutoff. It keeps one batch
per frame and level. A space's batch holds its own rooms, and a space's footprint is a tile in the frame around it.
The rooms built in detail hide their instances. With Discovery on, undiscovered rooms are fogged instances, so a
discovery costs one instance write.

- **On a load**, the loader's `ground` stage makes a `GroundModel.GroundTable`: level 0's rooms in map order, with
  rectangle, colour, kind, roads and rank. It also makes the roads' offsets (`RoadFacts`). `MapHorizon.take_ground()`
  keeps the table if `GroundModel.holds()` after `commit()`. `start_batch()` then runs `GroundModel.batch()` on a
  worker (owner `level0`) to fill the MultiMesh buffer, which the main thread sets once. Beside it, the land's base
  raster (`GroundRaster.build()`, owner `ground_base`) is made from the same table. The level is kept once both are
  in, or after `GROUND_WAIT_USEC` = 1.5 s. Without a table, levels over `SPREAD_ROOMS` = 600 rooms are made over
  frames in `MAKE_CHUNK` = 32-room chunks.
- **Ahead**: level 0 is made ahead while the body is elsewhere (`prefetch()`), so the first step out of an instance
  finds it made.
- **Across a relayout**: `GroundDiff.changed_level0()` names the level-0 rooms whose place or ground changed, plus
  their neighbours. `WorldTerrain.take_relayout()` then calls `MapHorizon.adopt_layout()` and repaints only those
  cells (`GroundDiscovery.rooms_changed()`). These rebuild level 0 whole (`WHOLE`): a changed terrain or region
  colour, another stack of layers, or more than 2,000 rooms. In that case the relayout's own thread makes the new
  table (`Options.ground_prep`).
- `GroundModel.FrameMeter` counts level-0 main-thread work a frame. `tools/perf_probe.gd` prints it (`finish_level0_*`,
  `level0_batches`, `base_jobs`).

How the land itself is drawn belongs to `ground-and-ways.md`.

## Batching

Per-room nodes stay the source of truth. What exists:

- `ShapeLibrary` (`MaterialLibrary.shapes()`): built props share one mesh per class and parameter set, keyed at
  0.1 mm.
- `PropDetail`: pieces no taller than `KNEE` = 0.5 and no wider than 1.0, or any piece within `PIECE` = 0.4, cast no
  shadow. They are drawn only within `THIN_END` = 70 units of the camera (`near`/`normal`/`far` = 45/70/110). Set
  `INDEMMA_PROP_DETAIL=off` to keep every shadow.
- `tests/block_batch_smoke.gd` holds the invariant a block batcher must keep: every piece that should show is drawn
  exactly once through build, rest, wake, owner flip, rebuild, reveal, hide/show, retire and detach. No block batcher
  is built: `block_draws()` is 0.

## Start-up, renderers and the shader warm-up

The renderer is chosen per adapter before the engine starts. `RendererChoice` writes `user://renderer.cfg` and
restarts once. The decision record is [renderer-choice.md](../renderer-choice.md). `RenderPath.method()` says which
renderer runs, `srgb_output()` whether it is Compatibility, and `sun_gain()` gives `SUN_GAIN_RD` = 2.3 on Forward+
and Mobile. Colours are authored in sRGB and converted once (`src/runtime/world/shaders/colour_space.gdshaderinc`).

**Forward+ and Mobile** (`ShaderWarmup`, begun in `StartupWatch.begin_warmup()` beside the loader):

- The pass shows each *kind* on a hidden stage. A kind is a material or shader on a surface format and primitive.
  The kinds are `data/render/warm_kinds.json`, the held set, written only by `tools/warm_kinds.sh` (ADR 0271): every
  player body and creature model through `EntityView` (`figure`), the kits' and weapons' models through their owners
  with their own materials and the palette's (`catalogue`), a headless walk of five places (Bree, Fornost, the Grey Havens, Moria, Rivendell) for the geometry built
  in code (`walk`, rerecorded with `--walk`), and the twins of each (`twin`, `MaterialLibrary.twins_of()`: the
  see-through copy, the depth pre-pass copy, the nearest copy with its `front_depth` pass, the palette's faded twin).
  A kind that cannot be made is left out and named. `--check` and `tests/warm_kinds_smoke.gd` fail when the file is
  stale. Nothing of earlier play feeds the pass: a kind drawn that the set lacks is the log line "drawn but not held"
  and the long-frame log's `unheld_kinds`; the tour reports `unheld`, and `tests/unheld_kinds_ratchet.json` holds a
  ceiling for the walks into Bree and Moria that only falls. Each batch is
  about as many pipelines as the worker pool has threads (the kinds a batch binds learn the pipelines per kind from
  the asked counter, a meter), and it is shown once the shared proof (`CompileWait.shared()`) says everything asked
  before it is done. The materials are made the same way, a pool's worth at a time. No frame-time pacing, pause or
  settle (PERF.18).
- Every kind but the twins holds the load, the figures' first (`held_and_later()`, ADR 0271); the twins compile in
  the tail after the first view.
- A pass gone through uncapped writes a stamp (`user://warm_up_stamp.json`, by device: Godot, build and shipped kinds,
  device, view settings, shader cache files, pipeline cache present). A start whose stamp matches (`warm_by()`) holds
  nothing: every kind goes to the tail and the world is built at once (ADR 0242). A tail that grows the shader cache
  deletes the stamp. Online Play waits for `ShaderWarmup.done()` through `MapContext.world_ready()` (ADR 0209 item 3);
  offline never waits.
- `wanted()`: never headless or on Compatibility. `--warm-up=on|off` wins, then Game > Graphics…, then
  `default_on()`, which is on for Mobile and Forward+ on every adapter.
- An Intel adapter defaults to `--warm-hold=hidden` and a pipeline-cache chunk of `INTEL_CHUNK_MB` = 64. Other
  adapters default to the `blind` hold and the project's chunk. Other flags: `--warm-pass`,
  `--warm-free-view`, `--pipeline-cache-chunk`, `--warm-record` (a walk that writes every kind it meets to `user://warm_walk.json`, for `tools/warm_kinds.sh --walk`), `--warm-twins`.
- The twins (see-through and faded copies that play swaps onto standing pieces) do not hold the load: they are compiled after the first view opens, by a tail with its own view
  (`--warm-twins=after`, the default since 2026-10-29; `held` puts them back in the held set). No first view draws
  them.
- The sentinel: `user://warm_up.pending` is left during the pass, and a start that died leaves it behind.
  `DEATHS_MOST` = 2 deaths in a row for one renderer, adapter and driver (`user://warm_up.json`) switch the pass off
  there.
- Caps: the load is held at most `SET_CAP_MS` = 300 s and the first view `VIEW_CAP_MS` = 120 s. A pass is cold with no
  stamp for its device or where the shader cache gained a file during the set; a pipeline's time is no verdict.

**What the engine does** (Godot 4.7.2, read in its source; PERF.18 DESIGN-REVIEW 1.1, `<storage>/fable-perf18-24/`):

- A pipeline belongs to a shader and a vertex format (the arrays a surface has, how they are packed, whether a
  skeleton moves it): a box drawn in a shader warms nothing for a wall drawn in it. So the warm-up's set is of kinds.
- The renderer asks for a surface's pipelines on the worker threads as soon as an instance of it stands in the world,
  hidden or out of sight, provided some viewport draws 3D. A draw first asks for the specialised pipeline without
  waiting; if it is not there it takes the ubershader pipeline and waits for it (render_forward_clustered.cpp:505-533;
  pipeline_hash_map_rd.h:147-211). Only that path blocks a frame; specialised pipelines are background work.
- The counters (`CompileWait.pipelines_asked()`, FrameBudget's `PIPELINE_MONITORS`) count requests, not completions.
  Per surface the renderer compiles one pipeline per pass and per global feature met so far (sample count,
  separate specular, motion vectors, normal-roughness for SSAO/SSIL/SDFGI, shadow kinds, reflection probes); a
  feature met late recompiles every surface.
- Ubershader pipelines and shader compiles are high-priority tasks in the one WorkerThreadPool queue, which is first
  in, first out (core/object/worker_thread_pool.cpp `_thread_function`); specialised pipelines are low priority,
  held in a second queue beyond `max_low_priority_threads` and appended later. A main-thread wait for one new
  compile lasts as long as everything queued before it. A pool thread's `wait_for_task_completion` runs other
  queued tasks while it waits (`_wait_collaboratively`); a group wait does not. No compile task waits
  collaboratively.
- The pool has `threading/worker_pool/max_threads` threads, -1 meaning the processor count (main.cpp:2144); GDScript
  has no binding for the count, so `CompileWait.pool_threads()` derives it the same way, and
  tests/compile_wait_smoke.gd checks it against the threads that run tasks.
- Each pipeline made may write the whole pipeline cache under the rendering device's lock, whenever it grew by
  `save_chunk_size_mb` (0.25 in project.godot; rendering_device.cpp:8617-8672).

**The proof** (`CompileWait`, fact `start.batch_through`): `ticket()` names the next generation; `through(ticket)`
posts it (one high-priority marker task per pool thread) and answers true once every pool thread has run a marker
of a generation at least that new. Each marker notes its thread and holds it up to `HOLD_USEC`, or until every thread
is seen, so the others spread over the remaining threads; a round whose markers all ran short of the count is posted
again in a later frame, one marker per thread not yet seen, the threads seen so far still counting. Since a
thread takes tasks in queue order and finishes one before taking the next, a thread that ran a marker had finished
everything it took before, and everything queued before the generation was taken before its first marker. What it
does not cover: low-priority tasks still waiting for promotion (specialised pipelines, decision D1), and a task in a
collaborative wait on whose thread a marker runs (none of the engine's compile tasks waits so). No clock, settle
time or cap; a hold that times out is "not yet".

**Compatibility** keeps `MapLighting.warm_up()`: pieces drawn in the load's frames, capped at `WARM_CAP_MS` = 20 s.
It is needed because GL builds a program per light and fog combination. For the same reason `MapLighting` never
hides a light (`IDLE_ENERGY`) and keeps fog on at zero density.

`StartupMonitor.follow_graphics()` counts pipelines on Forward+ and Mobile ("Compiling shaders · N so far"). The step
ends after `QUIET_MS` = 1.5 s with none, or is capped at 5 minutes.

### Render scale and Dynamic resolution

- Only the root viewport's 3D is drawn at a share of the window and scaled up; the HUD, its text and every
  SubViewport (the minimap's cache, the profile portrait, the figure stage, the warm-ups' views) stay at full size.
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

1. Only `LayoutPipeline.commit()` runs on the main thread. `load()` and `relayout()` touch no Node, no
   `resolve()`-cache and no static outside their callees' guards (`layout_pipeline.gd` header;
   `tests/layout_pipeline_smoke.gd`: parallel and serial results equal).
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
9. A relayout invalidates only the frames `FrameDiff` names, and leaves level 0 kept unless `GroundDiff` says
   `WHOLE` (`tests/instance_cache_smoke.gd`, `tests/ground_diff_smoke.gd`).
10. Every piece that should show is drawn once, never twice (`tests/block_batch_smoke.gd`).

## Budgets the tests enforce

| Test (tier) | Holds |
|---|---|
| `long_frames_smoke` (nightly) | no frame of a walk through Bree and Fornost over 250 ms of main-thread time; median step frame ≤ 50 ms; room budget 400 |
| `instance_step_perf_smoke` (nightly, idle) | the step back into a kept Bree under 12 ms of script time, the step out under 16 ms |
| `reach_preload_smoke` (nightly, serial) | the step's own time under 16 ms median and 8 ms fastest; a standing fill under 40 ms a room, no fill frame over 100 ms |
| `instance_surround_smoke` (fast, serial) | the surround's build times |
| `frame_budget_smoke` (fast) | the caps 6/12/3 ms and the long-frame log |
| `startup_monitor_smoke` (nightly) | stage weighting, `QUIET_MS`, cold at `COLD_MS_EACH` |

Timing checks skip with "SKIPPED: machine busy" (`test_support.timing_check()`).

## How to verify

- Fast tier (`tools/quick_gate.sh` picks these by change; the verifier runs them at every head of main):
  `frame_cache_smoke`, `frame_budget_smoke`, `job_queue_smoke` (serial), `instance_surround_smoke` (serial),
  `ground_model_fixture_smoke`, `renderer_choice_smoke`, `render_scale_smoke`, `block_batch_smoke`,
  `warmup_default_smoke`, `zone_models_smoke`.
- Map tier: `layout_pipeline_smoke`, `instance_cache_smoke` (serial, timeout 900), `ground_model_smoke`,
  `ground_build_smoke`, `ground_diff_smoke`, `road_facts_smoke`, `room_data_cache_smoke`, `shader_warmup_smoke`,
  `seat_vertical_smoke`, `map_smoke`.
- Nightly: `long_frames_smoke`, `reach_preload_smoke`, `instance_step_perf_smoke`, `startup_monitor_smoke`,
  `parse_stress_smoke`, `instance_cache_smoke@full`.
- Numbers, not tests: `./run.sh --headless --script tools/perf_probe.gd -- --map=<map> [--load] [--room=ID]`, and
  `tools/reach_probe.gd`, `tools/crossing_probe.gd`, `tools/long_frames_probe.gd`.

## Switches

| Switch | Effect |
|---|---|
| `INDEMMA_REACH=off` | no reach preload |
| `INDEMMA_ROOM_PLANS=off` | every room built at once |
| `INDEMMA_FAST_ROOMS=0`, `--no-fast-rooms` | GDScript band bodies, one plan worker, no room data cache |
| `INDEMMA_PLAN_WORKERS`, `--plan-workers=N` | plan workers, 1 to 3 |
| `INDEMMA_KIT_WARM=0\|1` | kit file warming |
| `INDEMMA_ROOM_BUDGET_GB`, `--room-budget-gb`, `--cache-ram=`, `--cache-max=` | the memory budget |
| `INDEMMA_PROP_DETAIL=off` | every prop piece casts a shadow |
| `--render-scale=S`, `--dynamic-scale=on\|off` | the render scale and Dynamic resolution, for one run |
| `--warm-up=on\|off`, `--warm-hold=`, `--warm-pass=`, `--warm-twins=`, `--pipeline-cache-chunk=` | the shader warm-up |

## History

`git show docs-archive-d6:docs/map-loader.md`, `…:docs/instance-cache-design.md`,
`…:docs/level0-resident-design.md`, `…:docs/reach-preload-design.md`, `…:docs/batching-design.md`,
`…:docs/performance.md`, `…:docs/startup-and-warmup-design.md`, `…:docs/warmup-intel.md`,
`…:docs/forwardplus-switch-design.md`.
