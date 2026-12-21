---
id: "PERF.104"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.104 — Hanging props and wall art without whole-floor fields: a torch's spot searched on the walls, wall art fitted cheaply
## Goal and scope

A torch with no wall spot falls to PropAmounts.strewn_slot, which lays out a whole floor field (about 5300 spots, 16-27 ms) and projects the first ones to the nearest wall; wall art costs 10-43 ms a room. Search hanging props along the walls directly and make wall-art fitting cheap. Changes where some torches hang: a visible change, a look first.

Track: docs/plan/room-build-track.md (order, recipe, the bake split rule). Measured in PERF.100.

Fact and owner: none (performance only; where props stand keeps its owner, MapProps)

## Acceptance

- Torch rooms of the Halls: props piece under 5 ms each.
- Hanging props still hang on a wall, never in the air or over a way's gap.

## Validation

Halls loop; pictures of the torch rooms before and after for the user's look.

## Decisions and evidence

The user, 2026-12-12: "write down the plan, performance track. Pass it to the laptop to implement, one by one, in alignment with bake split, after the split is finished." Evidence: PERF.100's measurements, <storage>/perf/quick/2026-12-12-perf100-halls-*.

## Handoff / resume

Updated: 2026-12-12 (Europe/Riga)
Commit: none
Implemented: nothing yet
Validation: none
Next action: wait for the bake split to finish, then take it in the track's order
Blockers / unverified: the bake split (docs/plan/bake-track.md)

## Refresh 2026-12-22

The bake split no longer blocks this. FEAT.664 (the world prepared at start) has landed, and its switch `prepare_props`, on by default, makes each prop's meshes in Loading. The numbers here are from before that. The costly sort for a torch's place is fixed (e38e7f9337). Next: measure again, then keep or close.
