---
id: "PERF.3"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["FEAT.331"]
owner: "Coordinator"
---

# PERF.3 — asynchronous model loading with cheap stand-ins: never wait for a file in a frame
Depends on: PERF.1 (the load test tour)
## Goal and scope

The user's basic idea (2026-11-21): models load asynchronously, off the main thread; until a room's real model is
loaded, a cheap model stands in for it, and figures without their body yet get a dummy one. A frame never waits for a
file.

- A stand-in kit loaded at warm-up and kept: a cheap tree, bush, rock, wall, house, a dummy figure per main race and mob
  shape (taken in from PERF.12).
- KitLoad.scene() today waits for a file still being read (load_threaded_get) or reads it there and then; on 2026-11-20
  one frame waited 5.2 s (hrtimer_nanosleep) for a background read. Instead: the piece is placed with its stand-in, the
  file is asked for, and the real mesh replaces the stand-in once it is in (no visible pop where it can be helped:
  swap out of view or with a short fade).
- The long-frame log names the file of a slow read (today it names only the phase).

## Acceptance

- No frame in the tour has kit.load over 16 ms.
- Every model kind and figure has a stand-in; the stand-in kit's memory and the start's time are in the results table.
- A stand-in is replaced within a second or two of its file arriving; nothing stays a stand-in.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Assigned 2026-12-06 to Coordinator, with a Fable advisory review before implementation and after. The user, 2026-12-06 (verbatim): "I want the following tickets to be tackled: perf 14, perf 11, perf 3, perf 10, perf 2, and in the end perf 50 / release train should take: perf 18 perf 24 / bake reshaping takes: perf 15, perf 38 and perf 37 / Do a fable advisory review before implementation and after"


Frame 13648 of the cold run 2026-11-20: kit.load 5258 ms, of it 5171 ms hrtimer_nanosleep. Design call (how a stand-in swaps without a pop) for a Fable adviser if it stops the ticket.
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

### Slice 1 (2026-12-04, branch perf/no-file-waits-2; PERF.50 slice (d) 2)

Done: KitWarmer.ready_for() lost both time-outs (WAIT_MSEC 1.5 s, WAIT_READING_MSEC 6 s): a room ahead (the window's and
ReachPreload's rooms built out of sight) is built only once its props' files are in, its files go to the front of the reads,
a missing file holds no room, one held past 10 s is said once (no cap). The old time-outs were where a room was built on a
file in flight and KitLoad.scene() then sat in load_threaded_get() (the 1-5 s kit.load frames). KitLoad moved to
src/runtime/render; every model file the world reads goes through KitLoad.scene() (PERF.11). Rule test: kit_load_smoke's
warmer_holds() (a room held for a file not in, past the old time-outs, ready once it is in; a missing file holds none);
architecture_smoke's model_read kind forbids a model read past KitLoad (ratchet to 0).
Not done (the acceptance is not met): the body's own room is still built at once, so entering an area nobody read waits for
its files in the frame (MapWindow.warm_first_pending(): `id == current`), and a room's "likely" files (wall kits, ways,
feature pieces) are not waited for. Step 2 (build without the file, the room rebuilt when it is in) is a visible change held
by the Coordinator; the study found a null piece would be cached for good as a fallback in TerrainDressing.mesh_for(),
WallPieces (MaterialLibrary.shapes().built()), RoomWaysBuilder and NatureKit.clump(), so it needs one cache guard
(KitLoad.misses()) and a forbid check first: <storage>/houses-sides-1202/perf3/PLAN.md. Measurement: no tour run (arch's
slots held by the landing package); before/after numbers still owed.
