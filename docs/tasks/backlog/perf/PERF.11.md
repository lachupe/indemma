---
id: "PERF.11"
kind: "perf"
status: "open"
priority: "P1"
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

### 2026-12-04: slice of PERF.50 (blocked frame time under 15 ms)

Part of PERF.50 (one frame budget, a long-frame breaker, a ratchet); the C++ client engine is on hold, so this is the route. Priority raised to P1. 
The user, 2026-12-04 ~19:50: "About the C++ engine, lets no push this right now. Points: * transcript stays an issue * keybinds are ugly * networking is in c++ already, client directly should not have any issues, i guess? * engine in C++ will requre a rewrite in case we manage to go web, right? webassembly wont work, right? So, we got to focus on frame time, async processing and similar things. Frame time may be high, but blocked frame time must be below 15ms or so. If we will not manage to get that - then we need C++ engine etc. Write everything down in tickets (update PERF tickets), align with laptop and second agent on arch. Push for stabilization, but we shall place this topic higher on priority list." Earlier: "Player keypresses MUST be processed instantly."

### Slice 1 (WIP, 2026-12-04, branch perf/no-file-waits; stopped by the user's word, the Release train session takes over)

Done, not gated: KitWarmer.ready_for() lost both time-outs (WAIT_MSEC 1.5 s, WAIT_READING_MSEC 6 s): a room ahead is built
only once its files are in, its files go to the front of the reads, a missing file holds no room, a room held past 10 s is
said once (no cap). KitLoad moved to src/runtime/render; ModelTextures.load_scene() deleted, its 10 callers and two load()s
read through KitLoad.scene() (thread-aware); architecture kind model_read forbids a model read past KitLoad (left:
figures PERF.12, rig_pool cached, NatureKit.geometry_of worker). Rule test in tests/kit_load_smoke.gd. kit_load_smoke,
architecture_smoke, barrier_preload_smoke, graphics_settings_smoke pass headless. Not done: the body's room stand-in (step
2: a visible change; options with costs in <storage>/houses-sides-1202/perf3/PLAN.md, for the Coordinator/user/Fable), the
before/after measurement (no numbers yet), quick gate.
