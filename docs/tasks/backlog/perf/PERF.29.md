---
id: "PERF.29"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Blue Mountains"
---

# PERF.29 — doors, ways up and down and openings as models
Depends on: PERF.1 (the load test tour)
## Goal and scope

Doors (room_doors.gd, fence_doors.gd, inlay_door.gd, burrow_door.gd), the ways up and down (room_ways_builder.gd, way_builder.gd, way_openings.gd) and openings (barrier_opening.gd) are built in code and are often ugly. Replace them by models: door leaves and frames per culture, ladders, stairs, steps, openings.

## Acceptance

- The replaced or new pieces in use; the looks at least as good (pictures, the user's eye).
- Per tour view: build time per room, nodes, draw calls, triangles and GPU ms before and after.

## Validation

The load test tour (PERF.1) before and after, on the ThinkPad and on arch; quick gate.

## Decisions and evidence

Assigned 2026-12-06 to Blue Mountains, a Fable review first. The user, 2026-12-06 (verbatim), on PERF.26, 27, 28, 29, 9, 30, 31, 32, 35, 6 and 7: "All this to blue mountains, do a fable review first"


The user, 2026-11-21: "This are ugly quite often and should be replaced". Door models go through the model process (docs/model-requests.md). Part of PERF.9.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)
