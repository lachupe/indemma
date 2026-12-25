---
status: current
checked: 2026-12-21
---
# Performance

What a frame costs and where, how to measure it without fooling yourself, and what has been done about it. The first
optimization round of this kind ran on 2026-10-23 on the ThinkPad (Intel Arrow Lake iGPU); its record is below, with
the numbers, the dead ends and the open points, so the next round starts from it. Code wins where this differs.
Load tests and changes up to 2026-12-07: [perf/progress.md](../perf/progress.md).

## File map

| Path | Role |
|---|---|
| `src/shared/world/shaders/world_terrain_body.gdshaderinc`, `world_terrain_sampled_body.gdshaderinc` | the land producer's shader body (the pictures, run in `LAND_BAKE` by LandBake and the bake's far harness) and the placer's (ring 0's vertex stage, the levels read, the cut-outs, the cutaway, cut faces, the cover and the light live) |
| `src/shared/world/shaders/world_terrain_bake.gdshader`, `world_terrain_sampled*.gdshader`, `data/render/shader_materials/` | the producer and the placer (plain and lit) as files, each with its saved material (tools/shader_materials.py writes one for every shader file under src/): the export's shader baker bakes them, `LandBake.variant()` loads them. There is no full land shader (PERF.62) |
| `src/shared/world/shaders/mountain_surface.gdshaderinc`, `ground_surface.gdshaderinc` | the rock, scree and snow surface (biplanar); the ground's hex-tiled pictures |
| `src/runtime/world/world_terrain.gd` | the land node: the 8 rings (`build_rings()`, `follow_point()`), Land mesh (`ring0_cut_frame()`), Land detail (`land_bake_frame()`) |
| `src/runtime/world/land_bake.gd`, `far_levels_window.gd` | `LandBake`: the land's colour, normal and cover baked into 3 wrap-round near levels round the camera, a chunk a frame (Forward+ and Mobile, Land detail on); `FarLevelsWindow`: the far levels read from the release (PERF.38, PERF.62) |
| `src/runtime/world/land_rings.gd` | `LandRings`: each ring's spacing, grid, centre, square and hole (rings 1-7 hollow, PERF.37) |
| `src/runtime/world/ring0_tiles.gd` | `Ring0Tiles`: ring 0 as world-fixed tiles, 4x4 only in the lattice quads a cut crosses and the ring round them (`GroundHeight.quad_refined()`) (`tile_arrays()`, `folded()`) |
| `src/shared/map/height/ground_height.gd` | `drawn_ring0()`, `drawn_tiled()`: the surface ring 0 draws, where figures stand (`ring0_at()`) |
| `src/runtime/render/graphics_settings.gd`, `src/runtime/hud/graphics_dialog.gd` | Graphics > Land detail (off, low, medium, high) and Land mesh (4, adaptive, 2, 1); the presets |
| `src/runtime/render/shader_warmup.gd`, `src/runtime/app/startup_watch.gd` | the start's shader warm-up: only the kinds the settings, the start's place and the adapter's record call for (`ShaderWarmup.pick()`, the `needs` of `data/render/warm_kinds.json`); the land bake's variants are its heavy kinds, and `LandBake.warm_step()` compiles them itself only where the start's warm-up did not |
| `src/runtime/core/frame_budget.gd`, `src/runtime/render/worker_clock.gd` | the long-frame log and its owners; the worker threads' run time |
| `tools/frame_cost_probe.gd` | GPU and CPU ms of one view, row by row, each row between two base samples (A-B-A) |
| `tools/long_frames_probe.gd` | a walk through places, every frame over a limit named by its owners |
| `tools/headless_gpu_run.sh` | runs a probe on a chosen GPU off screen (cage or Xvfb), with the GPU's clock and load in `gpu.csv` |
| `tests/ring0_tiles_smoke.gd`, `tests/float_smoke.gd`, `tests/graphics_settings_smoke.gd` | the tiles whole and crack-free; where figures stand on both meshes; the rows |

## Waiting scenery

FrameBudget lends time left by the preceding queue immediately. A queue asking for work with
a priority and receiving zero can reserve a turn next frame. One frame of waiting offsets
one priority level. The reservation follows a smoothed charge bounded to 1–3 ms, always inside
the available time. Only one reservation is active. It ends on an offer or expires after a
frame without demand. If the same queue wins again after missing its reservation, earlier
optional batches yield until it gets its turn. Body work keeps its ordinary allowance.
If the deadline still prevents service, the queue rejoins at the back while its measured
wait keeps growing. The first call still goes to land while the horizon is building.
The ladder keeps its body-first ordering. An offer does not prove that the job finished.

SideDraw checks the baked tile index within reach on the drawn storeys before warming
unused wall styles. It checks the exact distance to each tile centre inside that square.
The local query and the worker results use the same reach test.

The side pieces are filled from `side_chunks.bin` in waves (`SideFill`, FIX.1190): the first wave holds the
`FIRST_WAVE` = 16 tiles nearest the body in the body's frame, each later wave twice as many up to `WAVE_MOST` = 256,
each chosen afresh from where the body is then. A wave's tiles draw as soon as it is made, so a frame entered while
the fill runs (an instance) gets its walls after at most the wave under way, never after the whole map. The tiles
under the body's room are uploaded at once, outside the stream slice, as the body's own room is built at once; the
rest follow in the slice. A changed distance dial fills again over the tiles shown, each tile replaced when its
wave is made.

Grass and other ground cover now report demand separately as `grass.settle` and
`cover.settle`. Their turns include collecting finished work, submitting plans for
nearby chunks and attaching the results. Hidden layers have no reservation. The
terrain detail mask can skip unchanged blocks of rows at the same origin. A change
of origin still compares overlapping cells and the entering and leaving strips.

## Predictive model reads

KitWarmer starts arrival, local space and nearby room reads before looking ahead.
If the link is quiet and reach has memory, queued moves come first among predictions.
Otherwise, with no moves queued, favour an exit aligned with the last step. Reuse
the reach list after that. A turn discards unstarted route reads. An active read
can finish. Background work starts only while fewer than two files are in flight,
leaving four of the six warmer slots available to immediate demand.

Then prefer locally popular models within the ordinary kit sweep. The client stores
only counts by hashed area and model path in `user://model_use.json`, up to 32 models
in each of 12 areas. The history is optional, decays on reload and is ignored on
a client version or world key mismatch. A path from history must already be queued
by the current kit. Returning to a held model refreshes its existing 60 second hold.
No model data is duplicated on disk. The I/O queue handles history reads and saves.

## Adaptive scenery budget

While connected, the link polls before MapWindow, which flushes queued console rendering and
the action facts before model callbacks and room work. Input, text, poll counts and the
backlog signal come from DelayMeter. No log or HUD refresh is required to react.

Ceilings per frame in order of precedence (ADRs 0364 and 0387)

| Situation | Maximum scenery time |
|---|---:|
| Packages left over after polling | 0 ms |
| Enemy player reported in the room | 1 ms |
| Character engaged or pinned, fighting stance, room fight or recent blow | 2 ms |
| Recent input, command, terminal text, delayed output or at least eight packages this poll | 2 ms |
| Incomplete information about the room or character | 4 ms |
| Quiet and moving | 8 ms |
| Quiet and still, capped FPS, at least eight pending rooms and waiting buildings combined | 20 ms |
| Other quiet stationary play | 15 ms |

Activity holds for 400 ms and danger for 1.5 s. Recovery adds up to 1 ms per 100 ms of
elapsed time, at most 1 ms in a single frame. Quiet play uses the selected frame period.
With a large queue the stationary target can stretch to 40 ms, keeping longer periods
when the player selects a lower cap. Pressure and uncapped play use the detail preset's
main thread target. Subtract the smoothed non-streaming cost and a 2 ms margin.
The normal 4 ms scheduling floor still yields to recovery, pressure and the actual
elapsed deadline. Combat and traffic also have a shorter wall clock limit.
An admitted task can overrun. The player's FPS setting stays unchanged.

Frame times shows the current reason and assigned allowance in the tooltip. Play records
include `pacing`, `target_us`, `catch_up` and `allowance_us` at the end of the interval. Use `budget_us` to compare with
the peak streaming frame. A queue length alone cannot establish what appeared on screen.

The room ladder can yield between items, gem stands, zone dressing, occupants,
surfaces and material retention. The completion callback has its own `room.dressed`
scope. Within `room.props`, `props.items` covers item selection, `props.slot` covers
ordinary placement checks and fallback search, and `props.nodes` covers holder
creation and dressing. Nested costs are subtracted from the parent. Each reported
owner is a total for the frame and can include multiple rooms.

## Reading the play trace

With View → Frame times on, hover or click the FPS field for the last completed interval (about one second), with
the two delays. An em dash means no sample. The slow-frame number takes the warning colour when a peak exceeds
DelayMeter's 33 ms target or a frame exceeds 100 ms.

The rotating local log at `user://logs/frames.jsonl` includes `play: true` records while online
or receiving packages. Read `span_us` for elapsed time, which can run long during a stall.
`at_us` uses the client's monotonic clock. Long frames also include `play_state` at frame close.
These records contain counts, state flags and timings. They omit commands and output text.

| Field | What the interval measures |
|---|---|
| `send_us` | Worst matched input event to link handoff. Time before Godot handles the key and network transit are outside this figure. `unmatched` counts sends too far from the last input to match. |
| `show_us` | Worst output to frame draw, including packages held over. The embedded core timestamps its read. The WebSocket path starts at delivery after polling, so stutters before that need the poll gap. |
| `text_us` | First nonempty terminal output signal in a frame to post-draw, worst in the interval. This measures a draw opportunity. Text may be filtered, buffered or off screen. |
| `poll_gap_us` | Longest gap between main thread link polls. This includes the normal frame period. |
| `packages`, `output_chars`, `backlogs` | Packages entering decode, terminal characters and reports of more packages waiting. Divide by the actual span for rates. |
| `wait_frames`, `wait_queue` | Longest continuous wait for a positive offer among participating queues and the queue name. Counts frames since a denial. |
| `stream_over_us` | Largest positive difference between charged scenery time and its frame allowance during the interval. |
| `model_hits`, `model_misses`, `models_held` | Cumulative real scene returns and stand-in returns, then models held now. Count repeated lookups even when they share a stand-in. |
| `route_reads`, `hot_reads` | Reads started by a predicted room or the local hot list for this window. |
| `models_waiting`, `model_wait_ms` | Files with late callbacks and age of the oldest wait, across all views. |
| `visible_swaps`, `visible_swap_wait_ms` | Ready prop draws in the active window and the oldest time queued. Excludes props whose models have yet to arrive. |
| `side_wait_ms`, `side_last_ms` | Elapsed time for the current run of nearby side work, including denied turns, and duration of the last completed run. −1 means idle or no previous completion, respectively. Movement can extend a run. A drained queue does not guarantee final model callbacks or a presented frame. |
| `side_jobs`, `side_mesh_waits` | Active tile requests and cumulative worker deliveries that still needed mesh data in this window. |
| `held_us`, `stream_us`, `budget_us` | Peak main thread held time, peak charged streaming time and the allowance on that streaming frame. Peaks can occur on different frames. |

A timing of -1 means no sample. Combat and scenery are snapshots at the interval end.
`enemy_here`, `room_fight`, `fighting` and `pinned` use ActionFacts values 1 yes, 0 no, -1 unknown.
These describe reported room occupants and vitals. A brief change can fall between samples.
`room_rung` is the current view's construction stage (0 absent, 1 far, 2 shell, 3 props).
`rooms_pending`, `shell_queue`, `prop_queue` and `models_in_flight` are separate queues that can
overlap. `props_replaced` is the current ladder's cumulative count. None measures visible
completion. That still needs a matched reference view, including objects with no placeholder.

## Measuring

- **Where.** Iterate, capture and gate on the test machine (RTX 3060 Ti). Time on the ThinkPad only, in short
  runs: its GPU is the one that is slow, but long runs heat it and the user's work shares it.
- **Pairs under one clock.** The ThinkPad's GPU clock swings 430-1450 MHz (power limit PL4, heat): the same view went
  147 -> 314 ms in one run, and on 2026-10-23 night it fell to ~430 MHz for whole runs. Numbers from two runs do not
  compare. Compare inside one run: `frame_cost_probe` samples each row between two base samples, and has rows that
  switch the thing under test and back:
  - `--alt-land=res://x.gdshader --alt-repeat=N`: another land shader, `alt_shader` against `base_pair`;
  - `--bake --bake-repeat=N`: `base_live` (ring 0 drawn live) against `baked_ring0`;
  - `--mesh-rows --mesh-repeat=N`: Land mesh switched for the row (`mesh_4`, `mesh_2` against `--land-mesh`).
  A `base_pair` or `baked_ring0` row measures nothing but the noise; read it as that. `--only=` keeps the rows named:
  keep the live row where a `live` column is wanted.
- **GPU ms, not wall ms.** Off screen the wall time is the compositor's pacing (~55 ms on cage while the GPU was busy
  15-20 ms). Frames of exactly ~1000 ms are a window out of sight paced by Wayland (`ShaderWarmup.OUT_OF_SIGHT_MS`);
  they are not the game's cost.
- **Pictures.** `--shot=DIR` saves the base view, `--wireframe` a wireframe beside it: compare two meshes or shaders by
  pixel difference (animation and tree sway alone differ in ~0.03-0.24 % of pixels by more than 32).
- **Walks.** `long_frames_probe --places=bree,fornost` names each long frame's owners (`room.build`, `room.sides`,
  `kit.mesh`, `draw` ...); `--land-mesh=` for the land's part.

Example, the ThinkPad, ring 0 tiles against the 4x4 cut, baked, under one clock:

```
tools/headless_gpu_run.sh --out=DIR --method=mobile --expect=Intel -- --script res://tools/frame_cost_probe.gd -- \
    --map=MAP --rooms=7014 --census=0 --land-mesh=adaptive --mesh-rows --mesh-repeat=2 --bake --bake-detail=medium \
    --only=mesh_4,mesh_2 --measure=3
```

## The land's cost

The land between the rooms is a clipmap: 8 square rings round the point the camera looks at, each twice as coarse as
the one inside it. Ring 0 is the finest: 2-unit lattice quads (a room's cell is 16 units), drawn either as one mesh
(384 across, each quad cut 4x4, 590 k vertices, re-centred every 4 units) or as tiles (416 across, see below). Its
vertices stand on the cliffs' cut lines (`ring0_snap()`), so cliffs are vertical faces. Rings 1-7 together cost ~3 ms.

At 7014 (A Natural Bridge, Misty Mountains), the worst place found, before the round: ~147 ms GPU a frame on the
ThinkPad, ~130 ms of it the land, ring 0 most of that. What it was made of:

- the ground's pictures: ~41 ms (hex tiling, 3 taps a layer plus bump and broad, 4-5 layers: 30-45 reads a pixel);
- the mountain surface: ~15 ms (12 reads, run on every land pixel, mountain or not; its pictures uncompressed);
- the rest of the fragment shader: ~65 ms (~80 noise taps, ~25 height reads, the rooms loop);
- ring 0's vertices: ~35 ms that do not scale with pixels.

Not the cost there (each hidden or off, no gain over noise): sun and tree shadows, trees, props, land features, the
rooms' built geometry and grounds, scatter, figures, water, horizon. Towns with many built rooms were not measured.

### How the land is drawn

The land producer (`world_terrain_bake.gdshader`, the `LAND_BAKE` body) works the land's colour, its bumped normal and
what the cover reads of it per pixel. Two programs run it: `LandBake` in play for the near levels, and the bake's far
step (`bake/steps/far_tiles.gd`) once for the far levels; `LandBind` binds its inputs for both. The placer
(`LAND_SAMPLED`: about ten level reads; the cut-outs, the cutaway, cut faces, the cover and the light stay live) draws
every ring from the levels. There is no full land shader and no second drawing of the far levels in play. Graphics > Land
detail chooses the near levels' size (`DETAIL_TEXELS`); with it off, and on Compatibility (no LandBake), the placer draws
from the shipped far levels alone.

- Near levels (`LEVEL_UNITS`): 64, 192 and 512 units at Land detail's texels. Each wraps: a world point always has the
  same texel, so only the chunks the camera uncovers are baked. Their ground comes from the ground field's ring
  (`GroundFieldWindow`); a chunk waits for its tile.
- Far levels: 2, 8 and 32 units a texel, three passes each, shipped as BC3 tiles in four parts (ADR 0312) and held in
  rings of tiles (`FarLevelsWindow`, one array, DXT5 or RGBA8 where the renderer has no S3TC). Marsh and mountain shares
  are the alpha of passes 0 and 1. Each pass ships its mip chain to mip 2, the last its 4-texel apron holds (far file
  version 3, ADR 0312 of 2026-12-10): about 211 MB in the parts instead of 160, the far array about 21 MB of video
  memory instead of 16; the placer reads them with `textureLod`, the level from the pixel's size against the texel,
  clamped to the file's last mip.
- A ring reads three consecutive levels (`slots_for()`): near levels finest first, then far levels, the placer stopping
  where one covers the point and drawing sea where none does. Where two rings meet the outer reads the inner's
  coarsest level: no seam in look.
- A chunk (64 texels) a frame, in five passes, drawn by the producer on a flat grid seen from above in SubViewports of
  their own world and copied on the GPU the frame after. The producer writes alpha with `blend_premul_alpha` over a
  transparent target. A chunk not yet held shows the next coarser level.
- Mobile keeps LandBake as it was (its 3D target is 10 bits a channel; the user saw the pictures and accepted the
  difference) and reads marsh and mountain from the maps (`LAND_SHARES_FROM_MAPS`); Forward+ reads them from the levels.
- The reads of the placer and the producer are held to 16 texture inputs by `tools/shader_inputs.py`: placer 15 on
  Forward+, 16 on Mobile, 13 on Compatibility; producer 16, 16 and 15. Country, owned cells and regions' rock reach the
  producer as one array, `world_land`; no ceiling above 16 remains.
- `changed()` queues every chunk of the near levels again, the old texels shown until then. No mipmaps: the shader picks
  the level by the pixel's size.
- The variants are compiled before anything is baked (`warm_step()`, FIX.573). They are the warm-up's
  heavy kinds, the same materials it compiles (`WarmMaterials.material_of()`): where this start's warm-up showed both after a
  wait that went through (MapLighting's `FeatureWarm.seen`, read again each frame it waits), the bake starts at once;
  otherwise `warm_step()` shows hidden pieces of them and waits `CompileWait.begin_rounds()`: a high marker, then every
  worker thread broken off since, twice on every start (a pipeline's task waits inside its worker for its shader's
  compile, and the stamp does not see an edited shader), never the pool's quiet (FIX.1415: the quiet rule waited
  minutes for the game's own jobs), capped at 300 s from the land's setup, the marker's queue included. The log's
  `SHADER phase=land_warm|land_wait|land_first_pass|land_all_baked` lines say which way it took and what compiled at
  draw.
- The shader writes `to_output()` of sRGB colours and the viewport stores sRGB: the textures are read through a UNORM
  view where the viewport's format is sRGB.

## Done on 2026-10-23

| What | Where | Result (ThinkPad, 7014) |
|---|---|---|
| Land shader fixes, same look: the old flat rock skipped under the mountain surface; that surface off on gentle non-mountain ground; snow skipped far under the snow line; the ground's pictures faded under full rock; rock read biplanar (two directions, not three); rock bumps near only | `world_terrain.gdshader`, `mountain_surface.gdshaderinc`, `ground_surface.gdshaderinc` (perf/land-shader) | ~140 -> ~87 ms |
| Land bake, Graphics > Land detail (default Medium): ring 0's colour, normal and cover baked in 3 levels (64, 192, 512 units; 1024/1536/2048 texels), 256-texel chunks a frame, 3 passes; cut faces, cover and light stay live; the coarsest level must hold ring 0's square | `land_bake.gd` | ring 0 live ~64 ms -> baked ~17 ms |
| The bake's two shader variants compiled in the background and in the start's warm-up | `land_bake.gd` (`warm_step()`), `startup_watch.gd` (06f8e2264) | the first start's 29.7 s frame gone |
| Graphics > Land mesh: ring 0 cut 4x4, 2x2 or 1x1 | `world_terrain.gd` (`ring0_cut_frame()`) | 2x2: 1.41 M -> 0.52 M triangles, ~5 ms less baked; cliffs slope |
| Land mesh Adaptive, the default since 2026-10-24: ring 0 as world-fixed tiles of 32 units, 13x13, built once on the CPU from the map's cuts (`GroundHeight._cuts`); 4x4 only in cut lattice quads, an open edge folded to the end on its quad's diagonal side; tiles with no cut share one mesh; built a few a frame within 3 ms, one tile ahead | `ring0_tiles.gd`, `world_terrain.gd` (86cd6c47d, b41e3afde) | 590 k -> 70 k vertices, 1.4 M -> 0.32 M triangles; baked 64-70 -> 45-46 ms (throttled clock, one run); arch 16.1 -> 11.4 ms; same look |
| Where figures stand follows the tiles | `ground_height.gd` (`drawn_tiled()`) | float_smoke: 2856 of 98670 points off at() by > 0.1 (4x4: 1586), within its holds |
| The ring round each cut quad cut 4x4 too (FIX.268: the wandering cuts cross more quads; `GroundHeight.quad_refined()`, one rule for `tile_cuts()` and `drawn_tiled()`) | `ring0_tiles.gd`, `ground_height.gd` | float_smoke tiled on FIX.268's trial bake: 3954 -> 2046 of 97140 off (the untiled 4x4's own 2046); ring 0's square, 169 tiles: 7014 80.9 k -> 101.4 k vertices, Redhorn 15258 85.4 k -> 116.1 k, Broken Trail 8444 90.1 k -> 127.4 k (a 4-neighbour ring: 96.4 k, 108.4 k, 118.5 k; not measured on float_smoke); under the ~150 k where the count stops mattering |
| Cheaper vertex stage: the 4 corner heights in one `textureGather`, a quad's cut bits read once, the footprint mask once where no footprint is in reach | `world_terrain.gdshader` (ebe68a40c) | <= 1 ms: within noise |
| CPU (P.19): walls' ground reads, `boundary()`, SkyRule's sun and rock flanks, `MapOverlay.resolve()` memoised; KitWarmer reads kit trees, crags, way models, accents and wall kits ahead | 8f7360558 | arch Bree+Fornost: room.sides -19 to -22 %, room.build -8 to -11 % |
| CPU (P.19): a room's words read for props on a worker ahead of its build (`MapOverlay.derive_ahead()`, deleted at FEAT.126 stage 3: the client reads the baked props layer); KitWarmer sweeps its files a few times a second, not every frame | 49c2f0806 | KitWarmer 3.9 s -> 0.9 s over the walk |
| Two crashes the memos brought: `resolve()`'s memo filled from two threads (heap corruption), the props-from-words memos | 3b5905107, fix/overlay-memo-threads | correctness, no speed change |

The tiles in more detail: a lattice quad is cut where one of its four edges is (`GroundHeight.quad_cut()`). An edge
point of a cut quad stays only where the quad beyond is cut too; else it folds to an end of the edge, on the quad's
own diagonal side (north-west to south-east where i + j is even). Folding everything to the north-west flipped
triangles in odd quads; the rule was checked against every pattern of cut quads up to 3x3 (85 536) before the GDScript
went in, and `ring0_tiles_smoke` checks area, winding, edge sharing, no T-junction and the seams. A tile's skirt drops
only on the square's own edge (`ring_centre`, `ring_half`); the band to ring 1 is measured from `ring_centre`. The
square moves a tile at a time, its near edge at least 192 units from the camera.

## Levels of detail for meshes (PERF.42)

One place gives a drawn mesh its lighter levels for the distance: `ModelMeshes.leveled()`, called by the memo of meshes
made of model files (`of()`, `keep()`, `derived()`, `adopt()`) and by a worker that makes meshes ahead (BarrierPreload).
No kit calls `FarLevels.with_levels()` itself (facts row `mesh.levels` forbids it).

- **How a level is made** (`FarLevels`, FEAT.314): vertex clustering of the mesh's own vertices on a grid of 1/64 of its
  longest side, twice as coarse each level, at most five, kept where it drops 30 % of the triangles; a surface under 200
  triangles gets none. No vertex is added, so up close the mesh is the model's own. A level is keyed by its cell's size,
  which Godot compares with a pixel where the mesh stands (`mesh_lod_threshold`, written every frame by DrawReach).
- **Why not the import's levels**: they do not survive the copies the kits make (merged, centred, mirrored, turned), and
  the importer's simplifier stops early on Meshy's split, open meshes.
- **Copies**: `GpuReadback.copy()` carries the levels; a copy with moved vertices (turned, mirrored, stretched) gets
  its own when it passes the memo. A mesh is given levels once (the meta `far_levels`), whatever keys name it.
- **A batch is born with its scale** (facts row `batch.scale`, FIX.1502): `DrawReach.batch(instances, largest_scale)` is the
  one maker of a `MultiMeshInstance3D`, with `FarLevels.bias_of(poses)` as the scale; the registry forbids another, and a bare
  number outside the few drawers of sheets and marks without levels. Small pieces of a batch take its largest piece's level.
- **Cost**: clustering runs where the mesh is made (a worker for what is made ahead, else the main thread, once a mesh).
  A mesh with no heavy surface is told by its counts, without reading its arrays. The memo never reads a mesh back from
  the GPU for levels (`GpuReadback.at_hand()`): a mesh handed straight to the renderer stays as it is.
- **A MultiMesh** takes its level by its box and does not see its instances' scale: it is born with it (above), and its
  drawer keeps a batch about 16 units wide (`FarLevels.cells_of()`, FIX.578). On the
  distance dial that is multiplied by the size the dial draws its pieces at (world-streaming.md, The window).
- **What has no levels, and why**: `FarLevels.WITHOUT`, one list; `FarLevels.without(mesh)` names the reason for a mesh.
  The census: `tools/frame_cost_probe.gd` prints `FC levels room= without=<reason> class= meshes= nodes= tris=`.
  Models drawn as their own scene and wall-course slices are PERF.65.

## Mesh arrays without the GPU

Reading a mesh's vertices or a MultiMesh's rows back from the renderer makes the main thread wait for every frame of GPU
work in flight; on a Mac whose GPU watchdog kills long work it can lose the device (FIX.996, FIX.1001). So nothing on the
room build's path reads them back (facts row `mesh.arrays`):

- **One maker.** Every mesh built in code is born through `GpuReadback`, which says what is kept of its arrays:
  `made(tool)` / `add_held()` hold the arrays it was made from until someone first reads them; `commit(tool)` /
  `add_surface()` keep them as given, with their levels; `shown(tool)` / `add_shown()` keep none, for a sheet nothing
  reads (the land, water, the far ground, a room's floor). The row forbids a plain `.commit(` and
  `.add_surface_from_arrays(` anywhere else in `src/`.
- **One copy, shared.** The arrays hang on the mesh, so every node drawing it shares them; `GpuReadback.copy()` shares
  them with its copy until one is written. After the first read only one form is kept.
- **A read with nothing at hand** (a mesh declared shown, or one made outside the maker) still works, from the GPU,
  counted as `meshes` in `GpuReadback.count()`, and is an error line in a debug build naming the mesh and its callers.
- **A batch's rows** are read from `BatchPoses` (kept on the batch's node by its maker), never from the MultiMesh; a row
  of a buffer about to be set is read from the buffer (`BatchPoses.from_rows()`).
- **Triangles**: `GpuReadback.triangles()` and `faces()`; the architecture ratchet's `gpu_readback` kind also refuses
  `get_faces()` and `create_trimesh*` / `create_convex*` on a mesh.
- **The check**: `tests/room_build_readback_smoke.gd` builds a made-up map's rooms and asserts the count does not move.
  On a real map: a tour with `INDEMMA_READBACK_LOG=1` prints a `READBACK mesh` line for each one left.

## Dead ends (measured, kept out)

- **Folding the 4x4 mesh in the vertex shader** (the first Adaptive, 43ee63cca): the wireframe showed the fold right,
  the look the same, and no gain (19-22 ms against 17-18): every vertex still runs the vertex shader; only the
  triangles' area dropped. So ring 0's cost is its vertex count, not its triangles' size.
- **Tiles for frustum culling alone:** with the usual camera nearly all of ring 0 is on screen; worth something only
  looking along the ground (the tiles cull now anyway).
- **A cheaper vertex stage alone** (above): the reads were not the cost; the count was.
- **1x1 over 2x2:** nothing more gained (the vertex count stops mattering below ~150 k).

## Lessons for other shaders

- A uniform `bool` keeps all the code compiled: register pressure on Intel slows even the parts switched off. Use
  compile-time variants (`#define`, as `LandBake.variant()` puts in front of the code).
- A texture read after a per-pixel branch needs derivatives from before it (`textureGrad`), or quads across the branch
  take wrong mips. No vector indexed by a variable (SPIR-V OpVectorExtractDynamic); arrays are fine.
- Gate an expensive path by where it can show, with a margin that covers the noise; never compute what the next block
  overwrites.
- Count vertices: on the iGPU ~11 ns a vertex (590 k: ~6 ms) whatever the shader reads.
- Prove a mesh rule in a quick script over every small case before writing it in GDScript; the smoke found the flipped
  triangles the reasoning missed.

## Open

- The 300-700 ms frames while rooms build (`kit.mesh`, `room.dressing`, the spaces): the main thread waits on the GPU
  (pre-existing; the bake's chunks may add to it). The walk's `draw` waits were 71.5 s of 159 s of slow frames.
- Room exteriors and barriers: `room.sides` (9.1 s of the walk) and `room.dressing` (2.9 s); kit loads on the main
  thread wait on the disk.
- The land fragment shader live (Land detail Off): ~64 ms at 7014, mostly the ground's pictures and the noise.
- Re-bake on the detail and sight masks' changes; the store's mountain pack imported BPTC (store owner); Forward+ timing.
- Towns with many built rooms: not measured on the iGPU.
- The ThinkPad itself: its GPU clock throttles to ~430 MHz under load; the compositor (Hyprland) was seen at a full
  core.

Raw runs, logs and pictures of the round: the sibling `storage/tmp/perf-2026-10-23/` (its `RESUME.md` is the running
record, with the corrections).
