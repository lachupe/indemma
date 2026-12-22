---
id: "PERF.16"
kind: "perf"
status: "superseded"
priority: "P3"
area: "perf"
renamed_from: ["FEAT.344"]
owner: "unassigned"
superseded_by: "PERF.20"
closed: "2026-12-21"
---

# PERF.16 — batching: repeated pieces drawn together
Depends on: PERF.1 (the load test tour)
## Goal and scope

How and where (the user asked, 2026-11-21): Godot's Mobile renderer does not batch separate 3D nodes; each
MeshInstance3D is its own draw. Repeated pieces placed one node each pay per copy: the Bree census of 2026-11-20 had
the town wall piece wall_Mesh_0 as 992 instances in 749 nodes, 964 single MeshInstance3D nodes, wall-half 214 in 198,
buttress 165 in 155, corner 209 in 171. The thicket already uses MultiMesh (Side_thicket: 1,723 instances in 121
nodes), which is the way: one MultiMeshInstance3D per piece kind per room or patch, for the town wall pieces, the wall
kit pieces, fences, rocks and props that repeat. Code-made pieces that are the same shape share one mesh.

## Acceptance

- Draw calls per tour view down (Bree first), the CPU's render time with them; the looks unchanged.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

The census of 2026-11-20: 964 single MeshInstance3D nodes in Bree (1.5 M triangles).
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.


### Laptop run 2026-12-17 (evidence)

The user, 2026-12-17, about this laptop run: "Basically it was lagging a lot, still. Took some 10-20 seconds untol every detail loaded. Froze quite a bit".
Report: storage/perf/laptop-run-2026-12-17-2123.md (laptop, main 65f370d5d1, Godot 4.7.2, Intel ARL iGPU, render scale 0.7, BALANCED power mode, ~10 fps, GPU-bound: gpu p50 88 ms, frame p50 98 / p99 639).
laptop draw 19.4 s over 449 frames (avg 48 ms per frame), gpu p50 88 ms, GPU-bound on the iGPU: fewer draw calls through batching is a candidate lever.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)

## Later findings (2026-11-27, Godot features study)

Census of the Bree play view (arch, Forward+, `frame_cost_probe.gd --census=40`): the wall kits on the land
(`side_kit_draw.gd`, one MultiMesh per edge, mesh, look and shade) are 1,702 MultiMesh nodes for 2,092 pieces, 1.2 a
batch, every one a shadow caster; room props are 2,579 nodes for 2,579 pieces; the side pieces are batched well (228
nodes, 3,172 pieces). Draws: 713 at play zoom, 3,478 at zoom 150; the renderer's CPU 1.2 and 4.2 ms on the NVIDIA card,
so the gain is mainly on the laptop and in node count. First step: batch the side kits per tile part, mesh and look,
with the edge's fade per instance in INSTANCE_CUSTOM. docs/perf/godot-features-study-2026-11-27.md section 5.

## Superseded 2026-12-21 by PERF.20

Same outcome and yardstick: fewer nodes. Audit 2026-12-21, reviewed by Fable.
