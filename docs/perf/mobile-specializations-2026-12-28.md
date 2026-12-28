# Why 14 Mobile specializations appeared after replay

Keep the 448-sample replay. Restoring all 127 omitted samples still left 13 requests.
Drawing the plain river separately solved the dry case but raised the cost of first use
with the river in view. We discarded that change.

## What triggered them

In the filtered run, one frame showed 16 samples including `water_reach`, which reads scene
depth. When drawn individually later, 14 neighbours in that frame requested a specialization
each. All their bind counters stayed flat. No shader-cache miss or DRAW request occurred.

| Material | Mesh format in forward order |
|---|---|
| stand_in_held | 63, 9 |
| terrain_floor | 23, 39 |
| terrain_floor_cut | 39, 7 |
| tuft | 15, 23 |
| turf_blades | 536870975, 63 |
| water_crash | 63 |
| water_surface | 23 |
| waterfall | 57, 63 |

Reversing the challenge moved the charges for terrain_floor and water_surface from format
23 to 7, consistent with sharing. All 14 forward cases were already in the 448. The full
575-sample replay shifted batch boundaries. All 13 remaining requests again belonged to
the river frame. The laptop tour's 14 SURFACE events are a separate measurement.

## Holding the river in view

Godot 4.7.2 Mobile Vulkan, RTX 5070 Ti, 256 × 256 offscreen. Each series seeded all 575
cases once and copied that application cache afresh for each process. Startup PSO size
was 48.0 MiB. Driver disk caching was disabled. After replay we bound and revealed all
575 individually with three settling frames either side of the two draw frames. In wet
tests a second plain river stayed visible throughout the challenge. Adding it before
the challenge made zero additional requests. The isolated variant retired the previous
group before showing the river and retired the river before showing its neighbours.

| Replay and challenge | Samples | Replay specializations | Extra at first use | Combined |
|---|---:|---:|---:|---:|
| Original, dry | 448 | 459 | 14 | 473 |
| Original, dry reversed | 448 | 459 | 14 | 473 |
| Original, dry full | 575 | 453 | 13 | 466 |
| Mixed control, dry | 448 | 459 | 14 | 473 |
| Separate, dry | 448 | 443 | 0 | 443 |
| Separate, dry reversed | 448 | 443 | 0 | 443 |
| Separate, dry full | 575 | 443 | 0 | 443 |
| Mixed control, wet | 448 | 459 | 412 | 871 |
| Separate, wet | 448 | 443 | 442 | 885 |

Every replay requested 1,140 SURFACE pipelines. Every challenge requested zero SURFACE.
CANVAS, MESH and DRAW were zero in both stages. No skips or stale stamps. In the mixed
control the previous 16 samples were still visible for their second draw when the river
appeared. Together the two groups covered 30 wet specializations that the separate run
requested later. The combined wet count rose by 14 even after saving 16 during replay.

These are engine requests on a synthetic scene. They measure neither driver compilation
time nor a player stall. The wet case deliberately exposes every material to the river.
It gives no frequency estimate for a real room. The result covers plain water only.
Measure both scene conditions on an actual route before changing replay coverage.

Original build `f3fd6bb4b2`, experiment `161b4bad23` with isolation switched off for
the mixed control. Local evidence under `storage/perf/replay-pace-1228/` includes the
575 inputs, probe, attribution script and results, with the second series in `depth/`.
