---
id: "PERF.105"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.105 — Repeated props drawn as one batch per kind and room (torches, lanterns, columns, clutter)
## Goal and scope

Every prop is its own node tree. Repeated kinds in a room (torches, lanterns, columns, clutter) become one MultiMesh batch per kind and room, cheaper to make and to draw.

Track: docs/plan/room-build-track.md (order, recipe, the bake split rule). Measured in PERF.100.

Fact and owner: none (performance only; where props stand keeps its owner, MapProps)

## Acceptance

- Node count of a dressed room down; the same look.
- Picking, fade and detail thinning still work per prop.

## Validation

Halls loop node counts, gpu profile, the props and dial smoke tests.

## Decisions and evidence

The user, 2026-12-12: "write down the plan, performance track. Pass it to the laptop to implement, one by one, in alignment with bake split, after the split is finished." Evidence: PERF.100's measurements, <storage>/perf/quick/2026-12-12-perf100-halls-*.

## Handoff / resume

Updated: 2026-12-12 (Europe/Riga)
Commit: none
Implemented: nothing yet
Validation: none
Next action: wait for the bake split to finish, then take it in the track's order
Blockers / unverified: the bake split (docs/plan/bake-track.md)
