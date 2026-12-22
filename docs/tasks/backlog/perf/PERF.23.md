---
id: "PERF.23"
kind: "perf"
status: "superseded"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
closed: "2026-12-11"
---

# PERF.23 — merged static geometry per area (HLOD): a release step of the bake
Depends on: PERF.1 (the load test tour)
## Goal and scope

A whole area's static geometry (the land, the sides, walls, caves, roofs) merged into a few meshes per zone or
instance chunk, with a simplified version for far views, made by the bake as a last step. The zones and instances
are the split. A release switch: on for release bakes, off in development so a bake stays fast. The overlay is
the bake's input, so its geometry is in the merge (the user, 2026-11-21); only an edit made in the editor since the
last bake needs its rooms drawn live until the next bake. What changes in play stays out of the merge: trees (seasons,
leaves), discoveries, doors. The sides are the bake's already (SideDraw draws data/world/side_pieces.bin as MultiMesh
parts; RoomBuild.drawn_by_bake() stands the old per-room builders down on those edges), so the merge can start from
the bake's own placed pieces and the land.

## Acceptance

- Per tour view: draw calls, nodes and GPU ms with the merge against without.
- Pictures equal with the merge on and off; an edit made since the last bake still shows.

## Validation

The load test tour (PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

The user, 2026-11-21: "The bake could do merge step at the end, right? At least as a sort of optimization which we turn on for release". Design (chunking, what stays live, the far version) for a Fable adviser.
Filed 2026-11-21 from what large engines do that the first PERF list missed.

## Handoff / resume

Updated: 2026-12-10
Commit: ticket only
Implemented: nothing (answered by design, not built)
Validation: none
Next action: proposed: close, answered by PERF.43 (the sides already are static batches from baked data, one per
mesh per 16-unit part; a merged mesh per zone lowers draws, which are not the laptop's limit, and raises triangles in
view, FIX.578; design `<storage>/perf/hlod-1210/DESIGN.md` section 3)
Blockers / unverified: the tour (PERF.1)

## Superseded by PERF.36 (2026-12-11)

Folded into PERF.36 by its design (2026-12-10, section 5): answered: merged per room and material inside 128-unit tiles; per zone is refused by FIX.578; the far version stays PERF.43's far ring. Owner: the perf session.
