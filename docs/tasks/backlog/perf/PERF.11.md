---
id: "PERF.11"
kind: "perf"
status: "superseded"
priority: "P1"
area: "perf"
renamed_from: ["FEAT.339"]
owner: "unassigned"
superseded_by: "PERF.127"
closed: "2026-12-21"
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

Assigned 2026-12-06 to Coordinator, with a Fable advisory review before implementation and after. The user, 2026-12-06 (verbatim): "I want the following tickets to be tackled: perf 14, perf 11, perf 3, perf 10, perf 2, and in the end perf 50 / release train should take: perf 18 perf 24 / bake reshaping takes: perf 15, perf 38 and perf 37 / Do a fable advisory review before implementation and after"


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

### Slice 1 (2026-12-04, branch perf/no-file-waits-2; with PERF.3 slice 1)

Done: ModelTextures.load_scene() deleted; its 10 callers (wall_pieces x2, map_roof, smial_model, ship_model, portal_icon,
container_view, object_bridges, weapon_props x2) and two load()s (ground_items_view's herb, two_log_bridge's bark) read
through KitLoad.scene() (thread-aware: on a worker a plain load() touching none of KitLoad's state). architecture_smoke's
model_read kind forbids `load(...) as PackedScene` / ResourceLoader.load past KitLoad in src/ (ratchet to 0); left, each
allowlisted with its reason: retargeted_body x3 (figures, PERF.12), rig_pool x1 (has_cached only), NatureKit.geometry_of
(a worker's read). Not caught by the pattern, also the figures' (PERF.12): BodyModel.load_scene()'s `load(path)` and
MaterialLibrary.pin()'s load of a body's model. Look change: the bark of the two-log bridge now follows the Model textures
tier like every world model. Not done: the tour's numbers (no main-thread model load() in the tour).

## Superseded 2026-12-21 by PERF.127

PERF.127 loads all models before play; slice 1 is on main (4f53e74d50). Audit 2026-12-21, reviewed by Fable.
