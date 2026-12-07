---
id: "PERF.14"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["FEAT.342"]
owner: "Coordinator"
---

# PERF.14 — room building off the main thread, or its geometry saved in the bake
Depends on: PERF.1 (the load test tour)
## Goal and scope

The room's plans run on worker threads already (two plan workers, fast rooms), but the nodes and meshes are still
made on the main thread when a room goes in: side_draw, room.sides, room.build and the cave details showed there on
2026-11-20 (room.dressing 12.8 s, room.build 9.5 s, side_draw 4.1 s, room.sides 3.8 s over the logged frames). Move
what can be made on workers (arrays, meshes) off the main thread, so the main thread only adds finished nodes.

And move what never moves into the bake (the user, 2026-11-21): wells, springs, pools, black altars, statues and the
like placed by the bake, the game only loading and putting them. It has to correlate with what the game adds later
(room words read in play, overlay edits, discoveries): one owner per thing, no double adding.

## Acceptance

- The tour's main-thread room work per room halves or better; the looks unchanged (pictures).
- A list of the fixed things moved into the bake, each with one owner (bake or game), and a check that nothing is placed twice.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Assigned 2026-12-06 to Coordinator, with a Fable advisory review before implementation and after. The user, 2026-12-06 (verbatim): "I want the following tickets to be tackled: perf 14, perf 11, perf 3, perf 10, perf 2, and in the end perf 50 / release train should take: perf 18 perf 24 / bake reshaping takes: perf 15, perf 38 and perf 37 / Do a fable advisory review before implementation and after"


storage/perf/laptop-7fps-2026-11-20/NOTES.md step 4: side_draw 12.7 s, room.dressing 10.7 s, room.build 7.5 s of 127 s of long frames. Design call (bake vs workers) for a Fable adviser.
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

### Fable's decision after the laptop run (2026-12-06; <storage>/advice-2026-12-06/perf-models-decisions.md, <storage>/perf/models-1206/laptop/SUMMARY.md)

The laptop's road_crack_mirkwood leg is load-bound and belongs here, not to the model set: 89 of 91 steps late, worst about 15 s; slow frames owned by room.dressing 32.5 s, draw 7.0 s, room.props 4.4 s, room.build 2.3 s (kit_ms 207, swap 0). First: split room.dressing (Prof zones, tools/tracy_capture.sh) into plan, MultiMesh fills and node creation. Goal on the laptop preset, same tour: late steps at most 5 of 91, room.dressing no longer the first owner, held_over100 under PERF.50's ratchet. Judged by late steps and owner seconds, never the leg's median or fps.

### 2026-12-07: confirmed causes and measurement limits

[Rendering proof](../../../perf/rendering-proof-2026-12-07.md): FIX.991 records a repeated synchronous GPU readback in
`Palette.crowned()` / `surface_box()`, before the material cache and outside readback accounting. FIX.992 records named
construction work escaping the ordinary streaming budget. Controlled probes of main 151fe3ff5b reproduce both defects.
No runtime fix is included in that study.

The tour's owner seconds above assign the whole slow frame to its largest owner; they are not exclusive scope totals.
`late_steps` is a failure to become quiet before the next step, not input-event latency. Use actual scopes and held tails
alongside the route results; a timed-out settling interval does not establish a steady view. The whole-tour gain from
removing the newly identified readback is still unmeasured.
