---
id: "PERF.27"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Blue Mountains"
---

# PERF.27 — rocks as models: rock_mass, stand_ins and shape_library replaced
Depends on: PERF.1 (the load test tour)
## Goal and scope

The rocky hill round a cave seen from outside (rock_mass.gd), the stand-in shapes (stand_ins.gd: rocks, logs, mounds) and the boxes, cylinders and spheres of built props (shape_library.gd) are made in code; the white rocks are likely among them. Replace them by rock and prop models (a few variants, LODs at import).

## Acceptance

- The replaced or new pieces in use; the looks at least as good (pictures, the user's eye).
- Per tour view: build time per room, nodes, draw calls, triangles and GPU ms before and after.

## Validation

The load test tour (PERF.1) before and after, on the ThinkPad and on arch; quick gate.

## Decisions and evidence

Assigned 2026-12-06 to Blue Mountains, a Fable review first. The user, 2026-12-06 (verbatim), on PERF.26, 27, 28, 29, 9, 30, 31, 32, 35, 6 and 7: "All this to blue mountains, do a fable review first"


The user, 2026-11-21: "Should be replaced!" Part of PERF.9. Note: stand_ins.gd also draws the bake's side pieces (SideDraw) and is PERF.3's natural stand-in kit; replace its looks, keep the role.

## Moved up with the model work (the user, 2026-11-21)
Pictures and models now. The side pieces rock (82k records), stone (92k), block (90k) and scree (15k) are StandIns code
shapes drawn by SideDraw: their models are light only (100-400 faces), a few variants each, or the frame time rises.
The cave's outer hill (rock_mass.gd) needs a hill module with a mouth; later.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)
