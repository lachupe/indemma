---
id: "FIX.1196"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Cold start: no model read in flight more than 1 s past its own read time; first side wall within 2 s of first room geometry", "scenario": "The cause of the stall is shown in a log of the reads and the warm-up"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "A smoke runs KitLoad's reader while the RenderingServer is held and counts the files delivered"
deep_check: "The walls probe cold and warm on the test machine, before and after"
implementers: ["f0ffa217-da62-406a-9669-09db27bf1a09"]
stage: "gate"
branch: "fix/loading-preload-1216"
assignment: {"session": "f0ffa217-da62-406a-9669-09db27bf1a09", "machine": "archalpha", "started": "2026-12-16T19:32:05Z"}
---

# FIX.1196 — Model reads stall behind the cold shader warm-up: walls appear 10 s after the room
## Goal and scope

Request: the user, 2026-12-16: "Slow loading of the walls is still an immense issue. And sometimes models." and "Kits, walls, some of the most used models should be preloaded always. Before we release the game as "ready to be played"." The proposal naming this ticket was accepted: "Sounds good, file tickets (see new methods), start first tickets". All four quotes: [the plan](../../../plan/loading-track.md).
Outcome: on a cold start, model reads finish at their own pace while the shader warm-up runs; the walls of the start
room come with its geometry. Find why the reads stall (KitLoad's threaded reader and its delivery, the warm-up's use of
the loader threads or of the RenderingServer, the view hold) and remove that cause. Excludes the warm-up's coverage and
compile time (PERF.18's session).
Depends on: none. Built together with PERF.127.
Constraints: ADR 0242 (the warm-up gate and the stamp stay), ADR 0404, ADR 0019 (remove the cause, no retry or timeout).

Fact and owner: model.stand_in is read by `src/runtime/render/kit_load.gd`; the read order is KitWarmer's. A new row is
added only if the fix moves who decides when a read is delivered.

## Acceptance

- On a cold start with the walls probe, no model file stays in flight more than 1 s past its own read time while the
  warm-up runs (study: 77 files for 7.5 s; alone ~0.3 s).
- The start room's first side wall comes within 2 s of its first room geometry (study: 30.3 s to 40.5 s cold).
- The cause is written in this ticket with the evidence that shows it.
- Unchanged: a warm start's times (study: 12.2 / 12.4 / 13.1 s) do not get worse; the warm-up's gate.

## Validation

- Fast: a smoke that runs KitLoad's reader while a stand-in for the warm-up holds the RenderingServer and counts the
  files delivered (counts and states, no timings).
- Deep: the study's walls probe (`<storage>/loading-1216/walls.gd`, `walls_run.sh`) cold and warm on the test
  machine, before and after; later PERF.130's tour line.

## Decisions and evidence

- Study, section 3 "How long walls take to appear today" and "Unsure": the stall is measured, its cause not proven.
- Decided by the user 2026-12-16 (accepted proposal): acceptance numbers as above.

- Cause (found 2026-12-16): Godot 4.7.2's WorkerThreadPool runs low-priority tasks in at most
  `threads * low_priority_thread_ratio` (0.3) lanes, 3 on the test machine's 12 threads. ResourceLoader's threaded
  loads (`load_threaded_request`, KitLoad's reads) and the specialized pipeline compiles of the cold warm-up
  (`PipelineHashMapRD`, seconds each when cold) are both low-priority tasks, and so were the game's own JobQueue,
  tile ring, filler and horizon jobs (`Workers.start(..., false)`). The reads and the side-wall tile jobs waited in
  those 3 lanes behind the compiles: 12.5 s with reads in flight and none arriving, worst model wait 19.4 s.
  A `ResourceLoader.load()` from a pool task makes a low-priority subtask again, so the reads must leave the pool.
- Fix: KitLoad reads on one own thread (`KitLoad.Reader`, `ResourceLoader.load` from a non-pool thread loads on that
  thread); game work runs high priority (`Workers.start` default `high = true`), only the lane probes (CompileWait,
  LandBake's marker) stay low. The old `load_threaded_request` path in KitLoad is deleted.
- Measured (walls probe, test machine, Laptop preset, machine shared), before -> after:
  cold first geometry 34.4 -> 29.4 s, first wall 53.6 -> 29.9 s (gap 19.2 -> 0.5 s), walls clear 56.1 -> 29.9 s,
  longest no-arrival window 12.5 -> 0.2 s, worst model wait 19.4 -> 1.6 s; warm first geometry 12.1 -> 13.1 s,
  gap 0.2 -> 0.2 s, worst wait 1.3 -> 0.73 s. Runs: `<storage>/loading-1216/runs/walls-{before,after}-{cold,warm}`.

## Handoff / resume

Updated: 2026-12-16 (CET)
Commit: fix/loading-preload-1216 (with PERF.127)
Implemented: own-thread KitLoad reader, game pool work high priority; smoke `reads_beside_a_busy_pool` in
tests/kit_load_smoke.gd (fills the low lanes with blockers, the reader still delivers)
Validation: kit_load_smoke, kit_warmer_smoke, workers_smoke, architecture_smoke, scripts_compile_smoke; walls probe
cold and warm before/after (above)
Next action: land
Blockers / unverified: RigPool (figures) still reads with `load_threaded_request`, the same low lane; a follow-up
