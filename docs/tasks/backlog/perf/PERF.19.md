---
id: "PERF.19"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: ["FEAT.347"]
owner: "unassigned"
---

# PERF.19 — measure what a packed release build (.pck) changes in loading
Depends on: PERF.1 (the load test tour)
## Goal and scope

No packed file of our own (the user, 2026-11-21: a release build packs everything into a .pck anyway). Measure
how much of an impact it has: the tour run from an exported build against the project folder, disk reads and kit.load
times side by side.

## Acceptance

- The tour's disk reads (count, MB, wait) and kit.load times, exported build vs project folder, in the results table.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

assets/ is 3.0 GB.
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

## Later (the user, 2026-11-21)
Moved to the pre-release stage.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)
