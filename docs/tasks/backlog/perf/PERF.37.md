---
id: "PERF.37"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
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

[Terrain3D study](../../../reviews/terrain3d-study-2026-11-27.md), item 2. Rings 1-7 cost ~3 ms at play zoom
([performance](../../../current/performance.md#the-lands-cost)); the gain is likelier zoomed out (FEAT.198).

## Handoff / resume

Updated: 2026-11-27
Commit: ticket only
Implemented: nothing
Validation: none
Next action: measure the coarse rings' fragment share zoomed out on the tour, then build ring 1 hollow
Blockers / unverified: the gain is unmeasured
