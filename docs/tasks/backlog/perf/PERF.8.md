---
id: "PERF.8"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: ["FEAT.336"]
owner: "unassigned"
---

# PERF.8 — flat pictures (impostors) for far models
Depends on: PERF.1 (the load test tour)
## Goal and scope

Far trees and other far models drawn as flat pictures (billboards or octahedral impostors) beyond a distance, instead of meshes.

## Acceptance

- Far trees as pictures in the tour's open views; the triangle count and GPU ms drop; no popping at the switch (pictures).

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Design call (impostor kind, distance, how they are made: baked or at start) for a Fable adviser.
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)
