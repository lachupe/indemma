---
id: "PERF.22"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.22 — occlusion culling: hills, buildings and cave walls hide what is behind them
Depends on: PERF.1 (the load test tour)
## Goal and scope

No occluders anywhere (OccluderInstance3D: none; rendering/occlusion_culling off). Godot culls by the view's
frustum only, so what is behind a hill, a town's houses or a cave's rock is drawn all the same (the user: looking at
the horizon costs as much as one room). Occluders baked from the land's heights, the buildings and the caves (in the
bake, or at the room's build), occlusion culling on.

Occlusion culling never cuts the view: it skips only what is fully hidden behind an occluder from where the camera
is. Zoomed far out above the land, little is hidden, so it saves little there but takes nothing away; the land and
whatever is seen are drawn. Its gain is per frame (GPU time and draw calls); loading and making nodes are not touched. In a forest, trees are poor occluders (thin crowns); the land's hills, buildings and cave rock are good ones. What shrinks with zoom is the draw distances' business (PERF.4), which could follow the
zoom level: details off far out, the land kept.

## Acceptance

- Draw calls and GPU ms of the tour's town, cave and hill views down; nothing pops in at the edges of occluders.

## Validation

The load test tour (PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Godot 4's occlusion culling is on the CPU (a small depth raster); its cost is measured too.
Filed 2026-11-21 from what large engines do that the first PERF list missed.

## Later findings (2026-11-21)

The user: valuable in the forest when looking to the side; the gain is per frame (GPU and draw calls), not loading.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)
