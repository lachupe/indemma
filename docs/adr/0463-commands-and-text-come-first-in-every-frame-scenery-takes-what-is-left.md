# 0463 — Commands and text come first in every frame; scenery takes what is left, and is judged by both
Status: accepted, revised in part by 0601 (rules 10, 13 and 16)
Date: 2026-12-21   Decided by: the user (source decisions 2026-12-04 to 2026-12-16)
Tags: perf, input, streaming, combat, link, architecture   Tickets: PERF.50, PERF.88, PERF.90, PERF.112, PERF.116, PERF.117, PERF.118

Note: Accepted (merges five accepted decisions and parts of two more; no new rule).

## Evidence
- 2026-12-04: "Frame time may be high, but blocked frame time must be below 15ms or so. If we will not manage to get that - then we
  need C++ engine etc."; "the rendering of the main window may not block any of it" (0251)
- 2026-12-10: "This make sure we have a heartbeat and none of the graphics slowness completely freezes the UI, log & transcript and
  input/output." (0313)
- 2026-12-15: "Make sure networking and text rendering always have priority, especially in combat." (0364); "If enemy players are in
  sight - much stricter. Simple mobsbfighting also strict" (0363)

## Decision
**The measure** (from 0251)
1. Smoothness is a frame's **held time**: its process step whole (every wait inside our own work counts: a file, a lock, a
   build) and what the main thread ran of the drawing (the renderer's CPU, a shader compiled there). Waits for the GPU and the
   display after the work are not held time. One owner: `FrameBudget.held_usec()` (fact `frame.held`).
2. The goal is no frame held past about 15 ms in warm play. Total frame time may stay high for now. Cold start is outside it.
3. Every frame is counted (`HeldMeter`, a line a minute in frames.jsonl: median, p99, worst, frames held past 15, 33 and 100
   ms); the perf tour prints the same per leg. A frame held past the long-frame mark is logged with its owners and what the
   main thread waited on (`MainThreadWaits`, from 15 ms). A ratchet on the tour's held frames (over 100, then 33, then 15 ms) only falls.
4. The C++ client engine (native binds, aliases, key readers, the stall pane) waits. It comes back only if held frames cannot be
   brought under about 15 ms in GDScript with slices and worker threads.
5. Judge scenery work together with command handoff, output presentation, frame stalls and the state of the scene. A smooth frame
   with missing details is no improvement. The release client records short intervals: combat signals, traffic, text volume,
   unfinished room work. Unknown observations stay distinct. (from 0363)

**The order in a frame**
6. MUME's socket and the embedded core run on the link's own thread, whatever the frames do (`link.heartbeat`, `LinkThread`). The
   link's drain to the transcript is the first work of every frame. (from 0313)
7. Then queued transcript changes are applied and the action facts refreshed, before any scenery, model delivery included. (from 0364)
8. Scenery takes one slice a frame from one owner, `FrameBudget` (`frame.stream_slice`): the target held time less the base held
   time, between a floor and a cap. When frames are slow, the work spreads over more frames; nothing is forced because it is
   due. A piece's main-thread part is meant to stay under about 4 ms, measured as a warning, never a failure. (from 0313)

**During play**
9. Scenery yields to input, output, network backlog, combat and reported enemy players: the allowance falls at once, waits for a quiet
   period and rises gradually. A stationary character can be in danger or fighting, and a quiet link alone does not prove a
   room safe. `PlayPacing` reads the session's signals, whether or not Frame times is visible. (from 0364, 0363)
10. In quiet play the headroom comes from the selected frame period and the measured non-streaming work: up to 8 ms walking, 15 ms
    still. With substantial nearby scenery missing, a stationary player may spend up to 20 ms within a 40 ms frame target.
    Uncapped play uses the preset's target. (from 0387)
11. Offline keeps the older policy: the paced slice of 4 to 12 ms while walking, the 12 ms cap while the body stands still
    (`ReachPreload.standing_still()`: no step for its walk time, the camera still). Offline tools are unchanged. (from 0325, 0364, 0387)
12. The player's frame rate setting is never changed, and no gameplay limit is raised for a reservation. (from 0364, 0369, 0387)

**Sharing among queues** (from 0369)
13. `FrameBudget` shares what is left. A denied queue can reserve a turn within a later allowance. Nearby work comes first, waiting
    demand ages ahead of new work, unused time goes to the next queues, and expired demand and stale predictions are dropped. A
    reservation alone cannot increase the allowance (0387).
14. The land and the body's room stay first in their traversal (ADR 0476). Aim for 1 to 3 ms between yields. Share immutable side
    inputs and reuse likely models within memory limits.
15. Measure time without a turn, overruns and cache reuse; an offered turn does not show that a visible item was replaced, which is
    observed separately. Time placement, node construction and room completion independently. Report the effective target and catch-up
    state in play traces. (0369, 0387)
16. Optional starts stop when elapsed time uses the headroom. (from 0387)

## Why
Keys and text must never wait on the window's rendering, and one code path (GDScript, slices, workers) keeps the web build possible.

## Consequences
- The current limits per situation are engineering choices, listed in docs/current/performance.md.
- An operation already running cannot be preempted, so detail can arrive later and no frame rate or latency is guaranteed. Quiet
  catch-up can approach 25 FPS.
- The delay budget of 33 ms: ADR 0465. The link's per-frame limits of
  [0223](0223-no-message-from-outside-can-break-the-engine-the-game-or-the-renderer.md) apply to the drain.

## Replaces
- 0251: carried in 1-4. Dropped: the list of tickets reporting before and after.
- 0313: decisions 2 and 5 here (6, 8); 1, 3, 4 and 6 are in ADR 0476.
- 0325: decision 1 here (11), offline only (0364 replaced it for online play); decision 2 is in ADR 0476.
- 0363: carried in 5, 9. Dropped: "leaves ADR 0325's allowance in force" and "selects no new thresholds" (0364 and 0387 chose them).
- 0364: carried in 7, 9, 11, 12. 0369: carried in 12-15. 0387: carried in 10-13, 15, 16.

## Sources
ADRs 0251, 0313, 0325, 0363, 0364, 0369, 0387; docs/current/performance.md; docs/plan/room-build-track.md;
`src/runtime/core/frame_budget.gd`, `held_meter.gd`.
