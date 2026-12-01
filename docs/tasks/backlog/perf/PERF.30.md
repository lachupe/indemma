---
id: "PERF.30"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.30 — towns and villages drawn small as models
Depends on: PERF.1 (the load test tour)
## Goal and scope

A town or village drawn small on its footprint (town_model.gd, portal_icon.gd) is built in code. Rare, but replaced by models.

## Acceptance

- The replaced or new pieces in use; the looks at least as good (pictures, the user's eye).
- Per tour view: build time per room, nodes, draw calls, triangles and GPU ms before and after.

## Validation

The load test tour (PERF.1) before and after, on the ThinkPad and on arch; quick gate.

## Decisions and evidence

The user, 2026-11-21. Part of PERF.9.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)
