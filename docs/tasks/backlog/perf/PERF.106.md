---
id: "PERF.106"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.106 — The next place prepared before arrival: reach preload aims at the places the exits lead to
## Goal and scope

Arrival in a new place waits for its rooms. While the player stands still, reach preload builds the places the room's exits lead to into the resting pool, so a step into them is immediate.

Track: docs/plan/room-build-track.md (order, recipe, the bake split rule). Measured in PERF.100.

Fact and owner: none (performance only; where props stand keeps its owner, MapProps)

## Acceptance

- A step into a neighbouring place shows its rooms within a few frames when the player stood still a few seconds before.
- Memory within the cache budget.

## Validation

A walk probe across a place boundary; quick_gate.

## Decisions and evidence

The user, 2026-12-12: "write down the plan, performance track. Pass it to the laptop to implement, one by one, in alignment with bake split, after the split is finished." Evidence: PERF.100's measurements, <storage>/perf/quick/2026-12-12-perf100-halls-*.

## Handoff / resume

Updated: 2026-12-12 (Europe/Riga)
Commit: none
Implemented: nothing yet
Validation: none
Next action: wait for the bake split to finish, then take it in the track's order
Blockers / unverified: the bake split (docs/plan/bake-track.md)
