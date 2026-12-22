---
id: "PERF.4"
kind: "perf"
status: "superseded"
priority: "P2"
area: "perf"
renamed_from: ["FEAT.332"]
owner: "unassigned"
closed: "2026-12-05"
---

# PERF.4 — draw distances for trees, thicket and the other common pieces
Depends on: PERF.1 (the load test tour)
## Goal and scope

The census of 2026-11-20 (laptop-7fps notes): Side_thicket, the town wall pieces and the side trees had no visibility range end at all; 2-3 of 36 tree nodes had one. Give every common piece a draw distance (with a fade or HLOD), by kind, following Graphics > Props.

## Acceptance

- Every piece kind drawn more than N times in a tour view has a range end.
- The tour's triangles and GPU ms in the Mirkwood and Bree views drop; the looks at play distance unchanged (pictures).

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

storage/perf/laptop-7fps-2026-11-20/NOTES.md, census: forest 36.7 M triangles in visible instances, trees_1119 23.6 M, Side_thicket 8.0 M; Bree 10.4 M.
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

## Later findings (2026-11-21)

Draw distances could follow the camera's zoom (details off far out, the land kept). Some draw distances exist (14 files set
visibility_range_end; Graphics > Props near/normal/far); the census found none on the thicket, wall pieces and side trees.

Suggested approach (Terrain3D study, 2026-11-27, [note](../../../reviews/terrain3d-study-2026-11-27.md) item 1):
Terrain3D's instancer keeps one MultiMesh instance per kind per fixed 32 m cell, each with its own
`visibility_range_end` and fade, LOD meshes chosen by range, and a shadow-only low-LOD copy (`shadow_impostor`,
`last_shadow_lod`) so full-detail pieces cast no shadow. The same with Godot's own settings fits `map_filler.gd`,
`cover_clutter.gd`, `terrain_dressing.gd` and `wood_crowns.gd`. Read the HLOD and engine-features studies' notes
(2026-11-27) first: they cover the far end of the same pieces.

## Handoff / resume

Updated: 2026-12-05
Folded into PERF.41 (with PERF.40 and PERF.41 on branch perf/41-visibility): the same work, one rule for every decorative piece's draw distance by size and preset, following the zoom (src/runtime/render/draw_reach.gd). This record stays for
its evidence; the numbers are in PERF.41.
