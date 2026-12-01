---
id: "PERF.11"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: ["FEAT.339"]
owner: "unassigned"
---

# PERF.11 — loading off the main thread: use the engine's threaded loader everywhere
Depends on: PERF.1 (the load test tour)
## Goal and scope

Our own C++ (native/) is the band body and the gag index only; the background loading is Godot's own threaded loader (C++ in the engine), which KitLoad uses. Make sure every load goes through it and that the main thread never waits on it (see the never-wait ticket); a C++ loader of our own only if the measurements ask for it.

## Acceptance

- No main-thread load() of a model in the tour.
- If the engine's loader is the bottleneck, a measured case for our own.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

The user, 2026-11-21: "We do have loading in C++, we should just make sure we use it, right?"
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)
