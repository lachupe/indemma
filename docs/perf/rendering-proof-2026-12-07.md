# Rendering and streaming: checking the 2026-12-07 diagnosis

Studied code: main `151fe3ff5b`. User request: "Please, study the rendering code thoroughly and try to prove or disprove your readings."
The saved tours are on `perf/tours-2026-12-07`. No game code was changed by this investigation.

## Findings and strength of evidence

| Claim | Verdict | Evidence |
|---|---|---|
| Streaming causes long main-thread holds | Confirmed | Saved thread clocks and named scopes; synchronous dressing and filler construction in code |
| Foliage material preparation can synchronously wait for the GPU even with warm caches | Confirmed | Exact engine source and a controlled pending-work probe of the installed engine; FIX.991 |
| Repeated geometry copies are the main explanation for the machine gap | Not established; a stronger cause found | Copies are cached by mesh and palette; the measured kept-geometry copy does not wait for the pending dispatch, while a cached foliage material request does |
| The shared streaming budget accounts for the complete operation | Disproved for normal streaming | Named work is subtracted from the outer charge and does not itself consume the cap; controlled probe; FIX.992 |
| The edit machine has a substantial rendering cost | Confirmed | Per-leg GPU measurements, including the clean second runs |
| Full is limited only by the GPU | Unsupported | Main-thread holds coexist with high GPU times; settling reaches its timeout |
| The existing model probes prove the GPU is triangle-bound | Unsupported | Resident triangle counts differ from drawn primitives; GPU times drift within the probes |
| Swap alone explains the stalls | Disproved | Second runs still stall with zero process swap and almost no major faults |

The two confirmed defects have mechanisms matching the tours. The proportion of each tour's time that a correction would
recover has not been measured. No corrected full tour, Mobile comparison on this commit, or new edit-machine GPU run was taken.

## 1. Uncounted readbacks before the foliage material cache (FIX.991)

The ordinary kit-tree dressing path is:

`MapWindow.make_room` → `MapRoomView.build_map_room` → `MapTerrain.build` → `TerrainDressing.build_details` →
`TerrainDressing.lay_groups` → `DressingLook.material_of` → `Palette.crowned` → `Palette.surface_box` →
`RenderingServer.mesh_get_surface`.

`Palette.crowned()` calls `surface_box()` before looking up its cached crowned material. A cache hit therefore still
reads the surface. `surface_box()` obtains a whole surface dictionary to use only its `aabb` field. It does not go through
`GpuReadback`, open a `gpu.readback` scope, or increment a readback counter. The wait is included in its outer scope,
often `dress.lay`.

This is a full readback, not a cheap bounds query. In the installed engine's revision `ed1daf0bf`,
[MeshStorage::mesh_get_surface](https://github.com/godotengine/godot/blob/ed1daf0bf/servers/rendering/renderer_rd/storage_rd/mesh_storage.cpp#L586)
reads vertex, attribute, skin, index and LOD buffers when present, as well as returning the bounds.
[RenderingDevice::buffer_get_data](https://github.com/godotengine/godot/blob/ed1daf0bf/servers/rendering/rendering_device.cpp#L1167)
flushes and stalls for all frames before mapping the readback memory.

Other callers of `Palette.crowned()` include `RoomTrees`, the cached mesh preparation of `MapFiller`, and `SideDraw`.
Their call frequencies differ: it is not correct to say every one reads on every frame. `DressingLook.material_of()` is
particularly relevant because it requests a crowned material for each ordinary kit-tree batch, independently of the
geometry-copy caches.

### Controlled experiment

Two serial off-screen jobs on the test machine used its installed official Godot 4.7.2 (`ed1daf0bf`), Forward+, and a
640×360 viewport. The scratch probe extends `tools/gpu_sync_probe.gd`, preserving its controlled compute dispatch and
six discarded frames before nine timed calls of each kind. It creates one mesh with 8,514 vertices through
`GpuReadback.add_surface()`, supplies a leaf material, and warms the material and canopy-mesh caches before measurement.
No map, room streaming, file load, terrain or changing view is involved.

| Call, median ms | No synthetic pending work | Pending dispatch (`--pending=200000`) |
|---|---:|---:|
| Control | 0.012 | 0.030 |
| `GpuReadback.copy()` of kept geometry | 0.152 | 0.301 |
| `Palette.surface_box()` | 1.195 | 26.357 |
| `Palette.crowned()` with its result already cached | 1.199 | 26.384 |
| Mesh's cached whole-mesh `get_aabb()` | 0.012 | 0.039 |
| `TerrainDressing.canopy_mesh()` cache hit | 0.014 | 0.036 |
| `DressingLook.material_of()` for a cached kit-tree material | 1.390 | 27.419 |
| Bounds computed from kept CPU vertices | 0.116 | 0.243 |

All readback counters remain zero for the slow bounds/material requests. The copy case counts nine copies and zero copy
readbacks. The dressing-material case has one 100.656 ms outlier; its nine-call median is 27.419 ms. Neither these timings
nor the synthetic dispatch estimate the size of the edit-machine tour improvement. They prove the synchronous mechanism
and identify which of the tested calls incurs it.

The whole-mesh bounds and CPU-vertex calculations are controls, not proposed replacements. A multi-surface tree needs the
correct bounds of each leaf surface; using the whole mesh's bounds can change crown lighting. Fixing the source should
provide those facts from kept CPU surface data and retain a single owner of renderer readback and its accounting.

### Why the original copy hypothesis was too broad

`TerrainDressing._toned` and `_canopies` share meshes across rooms with the same mesh/palette parameters. They do not copy
geometry for every room. `GpuReadback.copy()` rebuilds meshes marked `WHOLE` from kept arrays and levels; other ArrayMeshes
use stored/imported surface data or an explicitly counted fallback readback. Copies still allocate and upload geometry,
but their repeated, dominant contribution to these tours has not been proved. A cached foliage material is already enough
to reproduce a GPU-sized main-thread stall with no geometry copy at all.

## 2. Normal streaming loses named work from its budget (FIX.992)

`FrameBudget.close()` records exclusive scope time in `_noted` and increases `attributed`, but does not increase
`_cap_used`. That is appropriate for attribution alone. `MapWindow.charge_split()` then computes its charge as elapsed
time minus the increase in `budget.attributed`. Consequently, naming a part of ordinary streaming prevents that time
from consuming the shared cap. This applies to measured `room.build`, `room.props`, dressing and nested work in the
operation charged by `charge_split()`.

The body's `close_spent(true)` is different: it charges its complete enclosing interval to the cap, including named
children, while keeping attribution exclusive. The defect is not that every use of FrameBudget has stopped working.

A scratch headless probe created a MapWindow and exercised the actual `lap()`, scope APIs and `charge_split()` in one
frame, with a 20 ms delay standing in for expensive work:

| Identical operation | Elapsed µs | Initial budget µs | Remaining budget µs | Charged to `fill` µs |
|---|---:|---:|---:|---:|
| Inside a named `room.dressing` scope | 20,103 | 6,000 | 5,977 | 23 |
| Without that scope | 20,070 | 6,000 | 0 | 20,062 |

Job `codex-budget-proof1207` exited 0 on the test machine. This proves an accounting defect independently of GPU speed.
Tests asserting that attribution-only scopes do not spend a cap remain valid in isolation; a regression check needs to
exercise their composition with the normal streaming charge.

There are also work units too large for any non-preemptive budget. `TerrainDressing.lay_groups()` is synchronous, loops
over its groups and instances, and has no yield or deadline. Deferred room plans move floors and band bodies onto workers;
the initial `build_map_room()` still runs dressing before those plans are completed. `MapFiller._process()` performs
`build_near(..., 1)` under an attribution scope, and `build_chunk()` synchronously poses and fills a complete chunk without
asking the shared budget. One chunk per frame is a count limit, not a millisecond limit.

Saved corroboration: edit-machine second Laptop-preset run, frame 5890, has work 1,320.47 ms, held 1,339.31 ms, own-thread
run time 932.43 ms, blocked time 404.85 ms, `dress.lay` 465.247 ms, and budgeted owners only 81.79 ms. `over=false` excludes
forced work by design and is not a claim that the frame met the responsiveness target. On the test machine, a 403 ms frame
in the second Full run runs on the main thread for 318 ms, including 208 ms in `map_filler`.

## 3. What the rendering code supports, and what remains unknown

Full changes many things together: scale 0.7 → 1.0, light → full tree models, near → far small props and filler reach,
no → all tree shadows, two → four cascades, low → high land detail, fine ground, plain → high water, and flat → volumetric
clouds. Scale alone changes pixel count by about 2.04×. The Full/Laptop difference cannot be attributed to one of these.

In today's clean second edit-machine runs, Mirkwood's GPU time is 37.68 ms on Laptop and 136.86 ms on Full. In Trollshaws,
Laptop GPU time is 8.02 ms but walking is only 6.5 fps: slow rendering alone does not explain that walk. Full Mirkwood has
a 388.5 ms stay median despite 136.86 ms measured viewport GPU time and reaches the 15 s settling limit. Calling it purely
GPU-bound or fully settled is too strong.

The rendering paths already have MultiMesh batching, FarLevels and spatial subdivision of filler layers (32-unit cells).
Ordinary palette foliage uses opaque shaders with discard, rather than transparent alpha blending. That rules out a blanket
"all leaves are sorted transparency" explanation, but does not establish that their fragment shading is cheap.
Distance-dial shrinking happens in the vertex shader: a zero-size extra instance still submits its geometry unless its
batch is also hidden. `MapFiller.cover_beyond()` already hides fully covered beyond-window layers, so it is also wrong to
say that no CPU visibility saving exists. No timing here quantifies the remaining invisible-vertex work.

The earlier model experiment at room 8778 changed resident triangles from 24.44 M to 18.24 M, but drawn primitives from
1.444 M to 1.506 M, with 760 draws on both sides. Resident triangles are not the amount rendered. Its individual hide
rows sometimes get slower after geometry is removed (for example 32.94 → 41.09 ms with room props hidden). Independent
baseline and hide rows without adjacent control samples do not isolate shader, triangle, overdraw or clock effects.
Use a settled same-view A–B–A measurement to assign steady rendering cost; do not derive it from a cross-preset tour.

## 4. Reading the tour correctly

- `owners` assigns a complete slow frame to its largest owner. The 66 s dressing figure is not a sum of dressing scopes.
- `io_wait_s` is the change in machine-wide `/proc/pressure/io` time, not this process's measured disk blocking.
- `until_quiet()` starts the stay after its timeout even if the app remains busy. `busy()` also does not explicitly check
  every asynchronous producer, including the filler and land-bake queues. A stay label alone does not certify no work remains.
- The walk uses absolute deadlines. Once it is behind, successive `go()` calls can run without an intervening sampled
  frame. Zero step latencies can be catch-up artifacts; `late_steps` means the previous step had not become quiet before
  the next, not measured input-event latency.
- Total GPU/draw/primitive columns are medians over pooled stay-frame samples. A fast leg supplies more samples than a
  slow leg; the total can hide a bad scene. Inspect each leg.
- The Laptop preset does not select the Mobile renderer. The tour explicitly ran Forward+ and clears the FPS cap.
  These results do not measure the automatically selected Mobile path of ordinary edit-machine play.

## 5. Evidence and next discriminating measurement

Raw scratch files on each machine: `<storage>/perf/render-proof-1207/`:

- `palette_sync_probe.gd`, extending the unchanged `tools/gpu_sync_probe.gd`;
- `idle-b/godot.log`, `pending/godot.log`, their `meta.txt` and GPU monitoring files;
- `budget_probe.gd`, exercising the production budget APIs;
- `budget-proof.log` and the selected saved tour frame records.

Jobs: `codex-palette-idle1207b` (exit 0, 8 s), `codex-palette-pending1207` (exit 0, 12 s),
`codex-budget-proof1207` (exit 0, 5 s). The first idle probe failed to parse under strict Variant warnings and was corrected
before either reported run. No gate was run: this branch contains documentation and open findings only.

The next causal whole-tour comparison should change only the shared surface-bounds/readback path, then run the same warm
Laptop-preset tour, renderer and display on each side. Compare actual exclusive scope totals and main-thread held tails,
with readback coverage including every fallback. Budget accounting is separately reproducible and should get an invariant
test that naming a scope cannot create more available time. Neither task is implemented by this study.

## 6. Coordination and an independent check of the implementation branch

The user subsequently requested cooperation with the existing performance agents on both machines. Findings, probes,
the two open tickets and proposed source-level fixes were posted through `tools/channel.sh`. No duplicate runtime
implementation was started here. The exposed Codex tools do not include the other agents' direct SendMessage endpoint;
the channel posts request relay to the edit-machine agent and confirmation of implementation ownership.

The test-machine agent acknowledged at 20:48 Europe/Berlin: FIX.991 is theirs on `perf/14b-dressing`; FIX.992 is unclaimed
under PERF.50; FIX.993 is the separate HUD finding. They confirmed both edit-machine readers use this channel and no
separate cross-machine endpoint exists. The `new` cursor is shared per machine, so simultaneous readers can consume
each other's unread marker; a bounded `tail` recovered the replies. The agent reported accepting both bounds edge cases
below. Full-frame elapsed time versus complete streaming-interval charging was sent back as a contract distinction for
the budget implementation, not silently chosen by this study.

The test-machine agent committed a shared `GpuReadback.surface_box()` implementation at `839ba6fb00`, then removed the
Palette forwarding wrapper at `8ac1e93fa2`. The independent job `codex-palette-fixed1207` exercised the same pending-work
probe against that agent's worktree, after the job queue admitted it. It exited 0 in 13 s:

| Warm call with the same pending dispatch | Main median ms | Implementation branch median ms |
|---|---:|---:|
| Surface bounds | 26.357 | 0.068 |
| Cached crowned material | 26.384 | 0.057 |
| Kit-tree dressing material | 27.419 | 1.139 |

This verifies removal of the synchronous wait in the tested cached path, not a whole-tour speedup. The active branch
advanced while/after the probe loaded its scripts: the probe successfully called the Palette forwarding wrapper, which
exists before `8ac1e93fa2` and is deleted by it. Treat this as a behavioral check of the implementation with the wrapper
present, not an exact-HEAD gate result. Raw output is `fixed-pending/godot.log` in the same scratch evidence directory.

Two boundary conditions were sent back for the implementation's checks: custom culling bounds must not move the
single-surface crown center, and cached surface bounds need appropriate invalidation when geometry is rebuilt in place.
The existing multi-surface leaf check is useful. A readback-counter-only test would pass the original bypass; the
architecture prohibition and behavioral pending-work check cover what that counter could not see.

The agent also recorded FIX.993 (HUD action buttons and target bar). A bounded reading found that `TargetBar.refresh()`
already has a signature guard before its visual writes, but computes action facts, labels, key hints and a long signature
before it. `ActionButtons.ask()` caches its answers and face redraws are guarded, but `refresh()` still repeatedly finds
entries, describes commands and resolves hints. These source facts were shared so the follow-up measures work before
the guards rather than assuming every frame rebuilds the visible HUD. No HUD timing or fix is claimed by this study.

## 7. Other GPU stalls: implicit mesh reads (FIX.994)

Follow-up user request: "Anything else, worth noting? shaders? other gpu stalls? models HLOD or LOD?"

The engine helpers used by several runtime callers read GPU arrays internally, outside the shared readback owner:

- `SightLand._crossed()`, `ModelSight.covers()` and `CaveKit.opening()` call `Mesh.generate_triangle_mesh()`.
- `FloorClear.tops()` and `turned_tops()` call `Mesh.get_faces()`.
- `MapRoof`, `TownModel`, `Smial`, `WayObject`, `RoomBorders`, `GrowthStems`, `WayOpenings`, `RoomPlinths` and
  `TerrainDressing.limb()` contain `SurfaceTool.append_from()` calls.

[Mesh::generate_triangle_mesh](https://github.com/godotengine/godot/blob/ed1daf0bf/scene/resources/mesh.cpp#L259)
reads each applicable surface's arrays on first use and then caches the triangle mesh. `get_faces()` uses that cache too.
[SurfaceTool::_create_list](https://github.com/godotengine/godot/blob/ed1daf0bf/scene/resources/surface_tool.cpp#L740),
called by `append_from()`, asks the source mesh for its arrays on every call. Even
[PrimitiveMesh::surface_get_arrays](https://github.com/godotengine/godot/blob/ed1daf0bf/scene/resources/3d/primitive_meshes.cpp#L162)
reads through RenderingServer: it is not the primitive's separate CPU `get_mesh_arrays()` method used by GpuReadback.

Controlled jobs `codex-implicit-idle1207` and `codex-implicit-pending1207` both exited 0 on main 151fe3ff5, installed
Godot 4.7.2, Forward+, test machine, 640×360. The scratch probe again extends the existing GPU sync probe and uses nine
timed calls after six discarded frames. The source ArrayMesh's CPU arrays are already kept by GpuReadback. First-use
cases create a fresh mesh for each call; the upload-only control separates its allocation cost. The cached triangle
case is prepared before measurement; appending uses the same prepared source repeatedly.

| Call, median ms | No synthetic pending work | Pending dispatch (`--pending=200000`) |
|---|---:|---:|
| Control | 0.019 | 0.031 |
| Fresh mesh upload | 0.151 | 0.186 |
| Triangle mesh, first request | 5.371 | 31.997 |
| Triangle mesh, cached | 0.012 | 0.015 |
| Faces, first request | 5.417 | 31.636 |
| Append from ArrayMesh | 1.862 | 27.351 |
| Append from SphereMesh | 1.864 | 27.091 |
| Kept CPU arrays | 0.014 | 0.019 |

All readback counters remain zero, including the slow cases. This confirms another bypass class, even with cached CPU
geometry available. It does not show how often each path runs in a tour or quantify its share of total stalling. The
triangle helpers are not a readback every frame after their cache is filled. A new process or a newly constructed mesh
needs its first triangle tree again, even if the tour is called warm because disk and shader caches are warm.

FIX.994 records one follow-up for this class. Solutions should generate triangles and append geometry from the shared
CPU geometry data, preserve surface/index/transform semantics, and cover implicit helper calls in the readback contract.
Only forbidding direct `mesh_get_surface()` misses these engine-mediated reads. The proof and correction to the original
expectation that PrimitiveMesh append would be cheap were sent to the other performance agents.

Raw evidence: `implicit_readback_probe.gd`, `implicit-idle/`, `implicit-pending/` in the same scratch evidence directory.

## 8. Shader candidates: source facts, no recovered-ms claim

**Stone detail still computes after its visible contribution has faded out.** In
`src/runtime/world/shaders/palette.gdshaderinc:254`, `surface_detail()` calculates a `near` multiplier that becomes zero
at distance or small screen size, then evaluates six 3D noise expressions before mixing their result by `near`. There
is no early return for that zero contribution. Keeping derivatives before any divergent branch matters when changing
this path. This is a concrete arithmetic candidate for the existing shader-performance work, not a measured cause of
Mirkwood's foliage cost: leaves normally use `detail_kind=0` and already return early.

**Plain water still carries a screen-texture dependency.** `water_ssr.gdshaderinc` declares `ssr_screen` with
`hint_screen_texture`; `water_ssr=0` returns from the reflection function at runtime. Both water surface shaders include
it. In the exact engine's Forward+ renderer, visible surface flags drive `used_screen_texture`, which triggers
[the screen backbuffer copy](https://github.com/godotengine/godot/blob/ed1daf0bf/servers/rendering/renderer_rd/forward_clustered/render_forward_clustered.cpp).
The uniform changes fragment execution, not the compiled shader's screen-texture dependency. Thus Plain can retain the
screen-copy requirement while skipping SSR rays. Its cost still needs a same-view compiled-no-SSR variant comparison.
This is GPU copy/pass work, not evidence of another synchronous CPU readback. Depth-dependent shore rendering is a
separate requirement and must not be removed with SSR.

**Full adds genuinely expensive shader features together.** Water High permits 32 SSR steps, with hit refinement;
volumetric clouds use a half-resolution ray march with density/light samples. Land has distinct baked/live compile
variants, but the sampled variant still runs live cover/light and can shade steep mountain faces live. None of these
can be assigned a millisecond share from the cross-preset tour. Pair variants/toggles against adjacent controls in one
settled view. Also, the second warm Laptop-preset tour still reports 115 pipeline creations: warm is not compile-free,
but that counter alone does not establish a compilation hitch. PERF.18 owns those gaps.

## 9. Models, LOD and HLOD

Ordinary mesh LOD is present, not absent: NatureKit's model path ends in `FarLevels.with_levels()` and optionally
`FarTree.with_far()`; SideKitDraw also applies FarLevels. Up to five clustered index levels are retained when they reduce
triangle count sufficiently; surfaces below 200 triangles receive no generated levels. Several special mesh types are
excluded. `DrawReach` sets the Laptop threshold to 2 pixels versus 1 on the normal/far detail rows. A current census
should measure actual eligible coverage, rather than repeat the older study's node counts as today's numbers (PERF.42).

There are practical limits. One MultiMesh takes one LOD decision for its bounds, not a different level for each tree.
Spatial subdivision helps: filler layers are already cut into 32-unit cells and side tiles into smaller parts.
`FarLevels.bias_of()` uses the largest instance scale in a batch, so a large instance can keep smaller siblings more
detailed. These are reasons to inspect batch distribution and actual drawn primitives before changing thresholds.
Shader distance-dial shrinking does not remove submitted instances/vertices; hiding fully covered filler layers already
provides one CPU-side saving. Do not equate visual disappearance with geometry culling.

The current main has far land/room symbols and mesh LOD, but no `visibility_parent` HLOD hierarchy or OccluderInstance
path. The missing HLOD is the intermediate region inside the detailed window: cheaper representations replacing groups
of rooms/buildings/vegetation before all that detail is constructed (PERF.23/43 and the existing draw-cost topic).
Merging a tile's detailed meshes into another full-detail batch is batching, not that replacement. Hiding an already
built detailed room does not recover its construction or memory cost. Dynamic doors, discoveries, figures and exits
must keep their behavior.

LOD index levels do not unload full geometry or textures; they primarily reduce drawn triangle/vertex work. HLOD can
reduce construction, nodes and memory only if it replaces the detailed representation and its lifetime. Far shadows
also deserve their own measurement: Full draws all tree shadows across four cascades, whereas Laptop disables them.
The earlier study's large shadow primitive shares are useful motivation, not a fresh GPU-time attribution for this main.

## 10. Offline ground combinations: the user's proposal is sound

The user's follow-up clarified that the bake means preparation before runtime: precompute texture combinations, give
a room a type number, and keep the corner blending. This is already the first option in PERF.33, paired with PERF.15.
It is not supplied by the existing 28-layer array. That array contains source pictures; it does not contain the finished
material recipes. An objection based solely on already having an array confuses ingredients with their composites.
This finding checks feasibility and the earlier intent; it does not approve an implementation or change ticket ownership.

### What the current code actually repeats

- `cover_ground.gdshaderinc:403`, `cover_read()`: fetch neighbouring base/region records, compute patch and region weights,
  accumulate up to 16 candidate kinds, merge equal entries with nested loops, rank the top three, decode their state and
  collect accents. These are pixel calculations, not a CPU decision made once for a room.
- `ground_surface.gdshaderinc:225`, `gs_layer()`: three albedo/height samples per hex layer, plus three normal samples
  when bump is requested. `gs_ground():253` can add a second, broader set of three albedo samples. This is up to nine
  explicit texture sampling operations for one layer when both scales and bump are active, before the surrounding
  cover/noise work. `ground_point():276` can evaluate multiple layers and height-mix their results. Hardware filtering
  can fetch more texels than this source-level sampling count; not every branch/layer runs for every pixel.
- `cover_state():702` and `cover_accents():715` apply more look-specific transforms, masks and noise.
- `land_paint.gdshaderinc:201` calls road painting, pools and kerbs. Road appearance and the room's ground appearance
  are separable from the particular route and width through that room.
- `terrain_body.gdshaderinc`, used by `terrain_land.gdshader`, is a separate procedural room-floor renderer. Changing
  only the continuous world's ground will not simplify that floor shader. Their shared replacement should own the
  material appearance without replacing either renderer's geometry or adjacency rules.

There is already a runtime cache, but it does not implement the proposal. `land_bake.gd:115` builds LAND_BAKE and
LAND_SAMPLED variants of the large shader; nearby chunks are rendered into three passes per level as the camera moves.
The sampled fragment path (`world_terrain.gdshader:1501`) avoids much of the main material graph, but keeps weather,
lighting, live steep faces and optionally `land_near_detail():1250`, which calls `cover_read()` again. Outer rings use
the live path on the studied main. An offline recipe library could simplify these consumers and remove the need to
evaluate the replaced graph in play, including in the runtime cache's producer. Keeping that producer unchanged would
retain its compilation and chunk-render cost. PERF.38 separately owns the outer-ring experiment.

### Size and conditionals matter too

The proposed benefit is both fewer pixel operations and a smaller compiled program. Godot's
[preprocessor documentation](https://docs.godotengine.org/en/latest/tutorials/shaders/shader_reference/shader_preprocessor.html#if-preprocessor-versus-if-statement-performance-caveats)
explains that runtime branches are still compiled, and their register use can matter even when a branch is not taken.
Uniform branches can be efficient; source length and the number of `if` statements alone do not identify the bottleneck.
The current graph also contains data-dependent loops, texture reads and material calculations. The source supports
removing that graph, but gives no quantitative compile-time or GPU-time saving for the replacement.

A room's type number should index texture data in one shared small shader, not select one new shader per recipe or
enter a large switch that reimplements all recipes. To achieve the compile benefit, remove the replaced graph from the
runtime program, or exclude it before compilation; merely giving it an off uniform keeps its compilation burden.
Export-time SPIR-V baking (ADR 0269) is a separate optimization: it does not replace the per-pixel material computation.

### Feasible structure and the limits of an exact match

Offline, evaluate each shared material recipe into tileable colour, normal/height and required surface data, with
mipmaps. Runtime reads the cell's recipe ID, samples its finished material, combines neighbouring finished materials
using lightweight edge/corner weights, then applies lighting and the genuinely changing weather/visibility effects.
Normals need corresponding transforms when tiles rotate or mirror. Bake outputs must remain unlit so lighting can change.

The corner rules must retain world alignment, winding edges, sharp-side barriers and continuous normals. However, the
existing graph mixes ingredients before several nonlinear operations, including height blending and top-three
selection. Mixing finished recipe colours is not mathematically identical. Preserve the intended seamless look and
validate junctions; exact equivalence may require auxiliary height/mask data or offline transition tiles for the pairs
and junctions that actually occur. Reusing the whole old cover decoder just for corners would retain much of the bulk.

Roads can use independently baked surface recipes, with the current route/width field selecting and blending them.
This avoids multiplying every ground recipe by every route shape. If exact room/path/region placement is baked instead,
offline spatial pages or tiles are another valid representation, with greater storage and invalidation needs; this
does not imply baking in play. Multi-scale noise, crop direction and position-seeded accent placement must be retained
as recipe variants, cheap independent masks, or spatial baked data rather than silently discarded. Changing reports
such as snow/wetness remain small live layers, or explicitly selected prepared states.

### Fresh input census, not an all-combinations assumption

A read-only census of the test machine's current `data/world/cover.json`, dated 2026-12-06, found 19,067 cover records.
Its SHA-256 is `cf7448120d7dbcf8ed3c5ff30d8101e1f038ccc7b978311852e25c1b37e5f985`. These are current input-key counts,
not completed texture requirements; position seeds, road shape, slope and neighbouring cells are not included.

| Key retained | Distinct keys | Keys covering 95% of records |
|---|---:|---:|
| Dominant base kind + state | 122 | 46 |
| Dominant base kind + state + variant | 138 | 48 |
| Exact base mixture + state + variant | 4,652 | 3,699 |
| Exact base + accents + state + variant + patch + desolation | 9,919 | 8,966 |
| Above plus region mixture | 17,007 | 16,054 |

Thus a small common library is plausible, but a single type number does not make all distinct exact appearances a small
library. Factor shared material recipes from spatial masks; count the selected representation rather than enumerate
every theoretical combination. The earlier PERF.33 count of 138 is historical; the fresh dominant-base-only count is
122, or 138 when the variant field is included. These definitions are explicit so equal-looking totals are not confused.

Memory estimates must include all shipped channels and mipmaps, not compressed download bytes alone. Illustratively,
138 recipes with two 8-bit-per-pixel block-compressed maps and a full mip chain occupy about 23 MiB at 256 square,
92 MiB at 512, or 368 MiB at 1024. Two uncompressed RGBA8 maps at 256 occupy about 92 MiB. These are format assumptions,
not measured imported sizes. Resolution is a real quality choice: a 256-square image over a whole 16-unit room gives
6.25 cm per texel, while a repeatable small-scale material tile can retain finer grain. The current fine-ground pass
exists to recover detail lost by a low-resolution spatial bake; the replacement must demonstrate close-view quality.

### What would prove the gain

Compare identical settled views with the old graph and the offline recipe consumer, keeping resolution, lighting,
weather and other geometry fixed. Include a room centre, four-way mixed corner, road junction, forest edge and steep
face; inspect close and distant views. Separately measure cold compile/pipeline time, warm land GPU time, actual imported
texture residency, load time and streaming holds. For an offline-only claim, verify the runtime no longer compiles or
evaluates the replaced recipe producer and does not quietly use a full live fallback in outer rings or room floors.
No replacement shader or trial bake was run by this study, so compile-time and frame-time improvements remain unmeasured.

Raw census script and output: `<storage>/perf/render-proof-1207/land_recipe_census.py` and `land-recipe-census.json`.

Follow-up diagrams and the pass/resource-budget analysis are in
[Land rendering: what runs where](land-shader-map-2026-12-08.md), including the reported Radeon Pro 5300M Mac failure.
