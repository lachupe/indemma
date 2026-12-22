---
id: "PERF.37"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
closed: "2026-12-16"
---

# PERF.37 — Land rings as hollow squares: no coarser ring rasterised and discarded under the finer one (Terrain3D's ring meshes)
Area: runtime: src/runtime/world/world_terrain.gd (`ring_arrays()`, `build_rings()`, `follow_point()`), shaders/world_terrain.gdshader
Depends on: PERF.1 (the load test tour)
Owner: unassigned

## Goal and scope

Every land ring except ring 0 is a full square (`ring_arrays()`), and each coarser ring discards the pixels over the
finer ring's square (`inner`, the first `discard` in `world_terrain.gdshader`'s fragment). The middle of the screen is
rasterised by up to 8 rings, and the inner-square test is a discard in every coarse ring's fragment.

Build rings 1-7 hollow, as Terrain3D does (12 tiles round a hole plus edge and fill strips for the half-step offset,
its `src/terrain_3d_mesher.cpp:119-247`, MIT): each ring's hole is the finer ring's square at its smallest offset, and
a strip one coarse step wide takes up the snap difference (`follow_point()` snaps each ring on 2 x its own spacing).
The inner-square discard then goes, or stays only inside that strip. The band ease, skirts and ring 0's tiles stay.

## Acceptance

- No pixel drawn by two rings outside the one-step strip; no crack or sky gap at any ring edge while the camera moves
  (all snap offsets).
- Tour numbers (GPU ms, fragment-heavy views, and zoomed out at 1500) with and without; kept only if it gains.
- Same pictures at play zoom and zoomed out.

## Validation

PERF.1 tour before and after on the ThinkPad and arch; a smoke over every snap offset of each ring (edges share
vertices, no T-junction); quick gate.

## Decisions and evidence

Assigned 2026-12-06 to Bake reshaping, with a Fable advisory review before implementation and after. The user, 2026-12-06 (verbatim): "I want the following tickets to be tackled: perf 14, perf 11, perf 3, perf 10, perf 2, and in the end perf 50 / release train should take: perf 18 perf 24 / bake reshaping takes: perf 15, perf 38 and perf 37 / Do a fable advisory review before implementation and after"


[Terrain3D study](../../../reviews/terrain3d-study-2026-11-27.md), item 2. Rings 1-7 cost ~3 ms at play zoom
([performance](../../../current/performance.md#the-lands-cost)); the gain is likelier zoomed out (FEAT.198).

## Decisions and evidence (2026-12-06)

Fable's design review (<storage>/bake-model/switch/FABLE-PERF-37-38-15-DESIGN.md, section 1), decided by Fable: no
Terrain3D tile assembly; one mesh function that leaves out the quads the finer ring always covers, shrunk by one guard
quad, so every left-out triangle lies strictly inside the `inner` discard at every snap offset: the same pixels by
construction. The `inner` discard, band, skirts, Ring0Tiles and LandBake are untouched; no shader change.

## Handoff / resume

State 2026-12-09: landed with PERF.38 (9d0410985, in c8bc04b50). Unverified: the gain of the holes alone (no A-B apart from the far levels); acceptance says "kept only if it gains".

Updated: 2026-12-08
Commit: branch perf/38-far-rings-merged (carries PERF.37's hollow rings with PERF.38, origin/main b7ac87b6e merged in)
Implemented: as below; unchanged by the merge (`land_rings.gd` merged clean).
Validation: tests/land_rings_smoke.gd green on the merged branch (57 checks).
Next action: lands with PERF.38's branch once the coordinating session has reviewed the merge.
Blockers / unverified: the gain alone (no A-B of the holes apart from the far bake).

Earlier state (2026-12-06):
Updated: 2026-12-06
Commit: branch perf/37-hollow-rings (from feat/split)
Implemented: `src/runtime/world/land_rings.gd` (LandRings: spacing, grid, coarse, centre, half, square, period, hole,
arrays) owns the ring geometry; `world_terrain.gd` loses ring_spacing/ring_grid/ring_coarse/ring_arrays and the ring
constants, `follow_point()`/`build_rings()`/`ring0_cut_frame()` ask LandRings. Holes: ring 1 44 x 44 quads (both forms
of ring 0), rings 2-7 45 x 45 (22 % of each ring's triangles).
Validation: tests/land_rings_smoke.gd green (every snap offset, both ring 0 forms, mesh rules; fails with no guard quad).
Next action: once feat/split runs on a current store: the probe A-B (frame_cost_probe at play zoom and --zoom=1500, two
commits), the tour for the record, one pair of off-screen pictures as a zero diff; quick gate.
Blockers / unverified: the gain; map tests on the branch (feat/split's store record names a world pack gone from the store).

## Current work 2026-12-15

The combined ring work merged in `fb33ab0f99`. Compare play and distant views with matching world data and measure the gain with PERF.38.

### Closed 2026-12-16
The user, 2026-12-16: "Close all perf tickets, no images really possible." Landed and waiting for verification; closed on that word.
