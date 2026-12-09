---
id: "PERF.42"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.42 — every drawn mesh has levels of detail (HLOD study, package 3)
Depends on: PERF.40. Study: docs/perf/hlod-lod-study.md.
## Goal and scope

Import levels are on for every model (generate_lods=true) and FarLevels makes levels where the kits copy meshes, yet
only 584 of 2,601 prop nodes at Bree and 527 of 994 in Fangorn have meshes with levels (scatter 1,094 of 1,966). Find
which paths draw meshes without levels (copies that skip FarLevels.with_levels(), pieces under TRIANGLES_LEAST, the
importer's early stop on Meshy meshes) and route them through it. A census line "drawn meshes over 200 triangles
without levels" as a ratchet to 0. Source models stay untouched (levels are index data only; mesh buffers are ~0.1 GB in all).

## Acceptance

- The census at 0; primitives in the map view down by the measured share; pictures at play distance unchanged.

## Validation

The study probe before and after; quick gate. No bake. Lands with PERF.41 as one code package.

## Decisions and evidence

Design calls, decided by Fable, 2026-12-09 (reading: `<storage>/perf/draw-cost-1206/poc/READING.md` section c):

- **One owner**: `ModelMeshes.leveled()` (facts row `mesh.levels`). The memo calls it in `of()`, `keep()`, `derived()` and
  `adopt()`; BarrierPreload calls it on its worker for the meshes it makes ahead, so `adopt()` finds them made. The three
  `FarLevels.with_levels()` calls in nature_kit, cave_kit and side_kit_draw are deleted; the row forbids the call anywhere
  else in src/ (known: none). `FarLevels` moved from rooms/ to render/ so the memo names it without an upward edge.
- **Never a GPU read back for levels**: the memo gives levels only where the arrays are at hand (`GpuReadback.at_hand()`:
  kept, held, or an imported file's). `with_levels()` reads no arrays of a mesh with no heavy surface (it read every
  surface before counting; a wall kit's plain box cost a read back). A copy of an imported mesh now reads its file's
  arrays (`GpuReadback.FROM`): it went to the GPU before.
- **Once**: a mesh carries the meta `far_levels` when it was examined (true: made; false: nothing won), a
  `GpuReadback.copy()` carries its source's levels, a mesh shared under two keys stays one mesh. No twin memo by source
  mesh: a maker that wants its own copy (CaveKit's open gate) gets its own.
- **A found bug, fixed at its source**: `SideKitDraw.mirrored()` copied every meta of its source, the levels' mark and
  the source's kept arrays with it, so `with_levels()` returned at once: mirrored wall kit pieces were drawn with no
  levels, and far_levels_smoke passed on the copied meta. It now makes its surfaces through `GpuReadback.add_surface()`
  and leaves the read back's metas and the mark behind; the memo gives it its own levels.
- **Hedge crowns and masses** get levels for the first time (they are memo meshes); BarrierBatch therefore sets
  `lod_bias = FarLevels.bias_of(placements)` as the other batch drawers do.
- **What has no levels** is one list with reasons, `FarLevels.WITHOUT` (`FarLevels.without(mesh)` names a mesh's):
  not_array, stand_in, blend_shapes, nothing_won, scene, built.
- **Out of this ticket, PERF.65**: models drawn as their own scene (houses, smials, ships, bridges, weapons: the row's
  `known` list of eight `KitLoad.scene()/instance()` files) and wall-course slices. Clustering a 10-50 thousand
  triangle house at first show on the main thread would bring back the long frames PERF.3 removed; it needs a worker
  and a swap.
- **The census ratchet is not in this branch**: its starting value needs a map-loading run. The census itself is
  (`FC levels` lines of tools/frame_cost_probe.gd).

## Handoff / resume

Updated: 2026-11-27
Implemented: nothing (study)
Next action: a per-path census of meshes without levels
