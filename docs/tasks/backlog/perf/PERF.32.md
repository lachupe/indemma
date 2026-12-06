---
id: "PERF.32"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "Blue Mountains"
---

# PERF.32 — bridges as prettier models
Depends on: PERF.1 (the load test tour)
## Goal and scope

Bridge decks, arches and abutments (bridge_arch.gd, bridge_abutment.gd) are built in code. Rare; replaced by prettier models.

## Acceptance

- The replaced or new pieces in use; the looks at least as good (pictures, the user's eye).
- Per tour view: build time per room, nodes, draw calls, triangles and GPU ms before and after.

## Validation

The load test tour (PERF.1) before and after, on the ThinkPad and on arch; quick gate.

## Decisions and evidence

Assigned 2026-12-06 to Blue Mountains, a Fable review first. The user, 2026-12-06 (verbatim), on PERF.26, 27, 28, 29, 9, 30, 31, 32, 35, 6 and 7: "All this to blue mountains, do a fable review first"


The user, 2026-11-21. Part of PERF.9.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)
