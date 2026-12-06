---
id: "PERF.28"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Blue Mountains"
---

# PERF.28 — roofs and ceilings as models, parts of the kit
Depends on: PERF.1 (the load test tour)
## Goal and scope

Roofs (map_roof.gd: the lid over a building) and ceilings (room_ceiling.gd) are built in code. Make them kit models: roof pieces per building look (ridge, slope, gable end, corner), ceiling pieces, placed as the walls are.

## Acceptance

- The replaced or new pieces in use; the looks at least as good (pictures, the user's eye).
- Per tour view: build time per room, nodes, draw calls, triangles and GPU ms before and after.

## Validation

The load test tour (PERF.1) before and after, on the ThinkPad and on arch; quick gate.

## Decisions and evidence

Assigned 2026-12-06 to Blue Mountains, a Fable review first. The user, 2026-12-06 (verbatim), on PERF.26, 27, 28, 29, 9, 30, 31, 32, 35, 6 and 7: "All this to blue mountains, do a fable review first"


The user, 2026-11-21: "We for sure need this as models and parts of the kit." Part of PERF.9.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)
