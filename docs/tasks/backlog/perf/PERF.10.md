---
id: "PERF.10"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: ["FEAT.338"]
owner: "unassigned"
---

# PERF.10 — streaming: every model read through the cache and read ahead
Depends on: PERF.1 (the load test tour)
## Goal and scope

KitLoad is the one reader of the kits' files, and KitWarmer asks for files ahead. Make sure every model path goes through it and is asked for ahead of need (none read on the main thread at first sight).

## Acceptance

- The tour's counts (KitLoad.counts()): no sync read in play.
- Every loader of models found and routed through KitLoad.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

src/runtime/rooms/kit_load.gd header.
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)
