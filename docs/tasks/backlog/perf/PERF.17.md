---
id: "PERF.17"
kind: "perf"
status: "superseded"
priority: "P3"
area: "perf"
renamed_from: ["FEAT.345"]
owner: "unassigned"
closed: "2026-11-21"
---

# PERF.17 — lower-detail versions for code-made meshes
Depends on: PERF.1 (the load test tour)
## Goal and scope

Imported models get LODs at import; meshes made at run time get none unless asked (ImporterMesh.generate_lods or our own). Give the numerous code-made meshes LODs.

## Acceptance

- Triangles drawn per view drop at distance; no visible popping.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Pairs with the replace-by-models ticket.
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

Superseded by PERF.9 (the user, 2026-11-21: code-made pieces are replaced by pre-generated ones, which get LODs at import).

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)
