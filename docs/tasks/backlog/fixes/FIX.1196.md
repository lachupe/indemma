---
id: "FIX.1196"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Cold start: no model read in flight more than 1 s past its own read time; first side wall within 2 s of first room geometry", "scenario": "The cause of the stall is shown in a log of the reads and the warm-up"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "A smoke runs KitLoad's reader while the RenderingServer is held and counts the files delivered"
deep_check: "The walls probe cold and warm on the test machine, before and after"
landed: "ae9d1772a49a 2026-12-16"
implementers: ["f0ffa217-da62-406a-9669-09db27bf1a09"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 00", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["kit_load_smoke"], "source": "storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "ae9d1772a49a 2026-12-16", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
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

- Review HOLD (Fable, 2026-12-16, `<storage>/reviews/loading-preload-1216-review.md`), fixed on the branch:
  - A read on the reader thread of a file whose resources connect `changed` while loading (an animation library:
    `dungeonkit/gate-door.glb`, `graveyard/crypt-door.glb`, `survival/chest.glb`) ends only after the main message
    queue's next flush (`resource_loader.cpp` `_load_complete_inner`). The main thread now never waits on the reader:
    `settle(true)` reads once and delivers what is in, `settle(false)` drops every read under way that is not kept
    (the Reader throws its result away), `close()` stops the reader and joins it only when idle, and the quit runs
    frames until it is. Remaining cost: such a file is delivered one main frame late. Smoke
    `animated_read_never_waited` (gate-door.glb: still read after 1000 ms with no main-loop turn; settle and close
    return; the reader ends once frames run). `reads_beside_a_busy_pool` waits by frames.
  - Game pool work at high priority is bounded: a queue's jobs (JobQueue, TileRing) run at most
    `Workers.queued_most()` at once (half the pool, at least two threads left to the engine), a start over the bound
    answers -1 and JobQueue offers it again at its next poll. Smoke `check_queued_jobs_leave_lanes` (workers_smoke).
  - `Reader.status()` asks a table, no scan of the queues.
  - RigPool's reads: its bodies are in the Loading step's list, so it finds them in the resource cache; its own read
    is left only for a body the list misses, and is counted as a read after the step (FIX.1198 holds moving it).
  - C++ is not needed (the user asked, 2026-12-16): the stall is the engine's shared worker pool, not GDScript; the
    reader has its own thread and the game's pool jobs are bounded so the engine keeps threads of its own.

## Handoff / resume

Updated: 2026-12-16 (CET)
Commit: fix/loading-preload-1216
Implemented: own-thread KitLoad reader that the main thread never waits on; game pool work high priority and bounded (Workers.queued_most)
Validation: kit_load_smoke (reads_beside_a_busy_pool, animated_read_never_waited, models_listed_and_loaded), workers_smoke (check_queued_jobs_leave_lanes), job_queue_smoke, kit_warmer_smoke, architecture_smoke; walls probe A/B above
Measured 2026-12-16, walls probe on the test machine (Laptop preset, machine shared with other sessions), main at
03db3353e7 against this branch, same tour and inputs, two runs each:
- start (loading_ms) cold: main 41.6 / 35.5 s, branch 42.4 / 49.1 s; warm: main 34.0 / 19.4 s, branch 20.7 / 19.3 s;
- first wall after first geometry, cold: main 16.4 / 9.3 s, branch 0.6 / 1.1 s; worst model wait cold 16.6 / 9.7 s ->
  1.3 / 2.5 s;
- stand-ins over the tour: main 147-200, branch 0; KitLoad releases: main 151-260, branch 0; reads after the Loading
  step: 0 (1,717 files kept);
- memory at the tour's end: RAM about 3.6 GB both, video 1.15 GB -> 2.81 GB; the step's line: "1717 models kept; the
  game holds 5.7 GB of RAM (4.0 GB more than before the step) and 2.6 GB of video memory";
- frame times, warm halls leg (median / p99 ms): main 9.3 / 44.5 and 10.4 / 46.2, branch 12.8 / 55.1 and 5.3 / 26.6;
  warm Bree: main 43.5 / 161.1 and 10.9 / 74.8, branch 8.5 / 86.8 and 4.2 / 43.1. The spread between two runs of the
  same side is larger than between the sides (gpu_ms itself moved 1.1-4.5 ms): no regression shown. Table:
  `<storage>/loading-1216/ab-final.txt`.
Next action: Fable re-review, then land
Blockers / unverified: RigPool's own read for a body the list misses (FIX.1198)

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 00

- reviewer: Stabilize evidence review, Sonnet worker list 00
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: kit_load_smoke
- source: storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
