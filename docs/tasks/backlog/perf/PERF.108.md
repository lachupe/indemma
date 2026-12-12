---
id: "PERF.108"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.108 — Ground and side layouts of a room baked: the game reads the ground and side facts instead of working them out per room
## Goal and scope

After props, a room's ground piece (MapTerrain.build, about 12 ms a room on the Halls) and its side facts (about 11 ms) are the largest run-time costs; both follow only from the map, the layout and the edits. Bake them as pieces of the store (per room, per edit) so the game reads them. Part of the room tiles' scope (PERF.36): agree the split with its owner before starting; never keep the run-time path beside the baked one.

Track: docs/plan/room-build-track.md (order, recipe, the bake split rule). Measured in PERF.100.

Fact and owner: none (performance only)

## Acceptance

- Ground and side-facts time per room on the Halls down to reading the baked pieces.
- The same ground and sides drawn (a picture pair of the Halls and one outdoor place).

## Validation

Halls loop; the bake step's own tests; quick_gate; NEEDS BAKE.

## Decisions and evidence

The user, 2026-12-12: "write down the plan, performance track. Pass it to the laptop to implement, one by one, in alignment with bake split, after the split is finished." Evidence: PERF.100's measurements, <storage>/perf/quick/2026-12-12-perf100-halls-*.

## Handoff / resume

Updated: 2026-12-12 (Europe/Riga)
Commit: none
Implemented: nothing yet
Validation: none
Next action: wait for the bake split to finish, then take it in the track's order
Blockers / unverified: the bake split (docs/plan/bake-track.md)
