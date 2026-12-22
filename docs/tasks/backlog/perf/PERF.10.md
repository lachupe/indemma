---
id: "PERF.10"
kind: "perf"
status: "superseded"
priority: "P2"
area: "perf"
renamed_from: ["FEAT.338"]
owner: "unassigned"
superseded_by: "PERF.127"
closed: "2026-12-21"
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

Assigned 2026-12-06 to Coordinator, with a Fable advisory review before implementation and after. The user, 2026-12-06 (verbatim): "I want the following tickets to be tackled: perf 14, perf 11, perf 3, perf 10, perf 2, and in the end perf 50 / release train should take: perf 18 perf 24 / bake reshaping takes: perf 15, perf 38 and perf 37 / Do a fable advisory review before implementation and after"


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

## Superseded 2026-12-21 by PERF.127

Every model is preloaded in Loading (ADR 0404 as amended), which replaces reading ahead; the KitLoad routing landed with PERF.11 slice 1. Audit 2026-12-21, reviewed by Fable.
