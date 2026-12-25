---
id: "BAKE.165"
kind: "bake"
status: "done"
priority: "P1"
area: "perf"
renamed_from: ["PERF.165"]
owner: "unassigned"
verification: {"measurement": "side_land.apply in the 'clock join' line of step 5's log is under 100 s in the next bake that grades all ways (965, 980 and 1,023 s on 2026-12-21, 32 s where they were read back)"}
topic_plan: "self"
fast_check: "test_piece_runner: the count's share of the time, the pages a worker copied, what the parent wrote is no worker's, a collection in a worker; test_runner_reads"
deep_check: "The seconds of side_land.apply in step 5's log of the next bake that grades all ways; the record of the peaks shows nothing, it keeps only larger numbers (PERF.171)"
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake", "mume-18"]
landed: "99e80a7f6d2c 2026-12-22"
landed_work: "99e80a7f6d2c"
review: {"reviewer": "a fresh review agent (REVIEW-165-166)", "day": "2026-12-22", "sha": "99e80a7f6d", "verdict": "land", "check": ["test_piece_runner.py", "test_runner_reads.py"], "measured": "the count of a worker's pages: 11.57 ms an item before, 0.35 ms after", "remaining": "side_land's seconds in a real bake; a pool of one worker still notes its parent's pages (PERF.171)", "source": "<storage>/bake-review-1221/checks/review/REVIEW-165-166.md: land with the repair and two small conditions, both met in 99e80a7f6d and the ticket", "topic": {}, "recorded_by": "2745cdd2-aab8-5221-8987-7075e448bfa1", "landed": "99e80a7f6d2c 2026-12-22"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# BAKE.165 — Bake pools: every task paid for a walk over its worker's whole memory, and every worker copied its parent's heap
## Goal and scope

Request: the user, 2026-12-21, on the bake review (`<storage>/bake-review-1221/REVIEW.md`, bug A): "Yes, please, fix two bugs."
Outcome: a bake pool costs its work and nothing else. Two faults with one place each, both in runner modules (bake/folders.json
`runner`), so no step's code key holds them and landing this wakes no step.

1. `pool_size.worker_peak_mb()` read `/proc/self/smaps_rollup`, which walks every page the worker holds, after every task
   (piece_runner `_run_chunk()`, `_in_order_task()`, the cave shell's `_pooled_call()`, the planes tiles). The walk costs 6 to 9 ms a GB; a
   side land worker holds 5.7 GB, and one way's grading takes 1 to 2 ms.
2. A pool's worker ran Python's collector over the heap it inherited. A collection writes into every object it looks at, so each worker copied
   its parent's heap. Only the planes tiles froze it first (planes_faces_stage.py, since 2026-12-15).

Scope: `bake/shared/pool_size.py`, `bake/shared/dirty.py as_worker()`, their tests. Not in scope: `piece_runner.py` (in the key of most steps),
the pools' worker counts, the recorded peaks.
Depends on: none. Related: PERF.2 (one memory rule for the pools), BAKE.164, PERF.110, BAKE.118 (the study of the single-core steps).
Constraints: ADR 0324 (the runner decides no output), ADR 0140 (workers do not bake).

Fact and owner: none decided; the memory rule stays `pool_size.workers_for()`.

## Acceptance

- The count of a worker's pages takes at most COUNT_SHARE of the time between two counts, whatever the length of its tasks.
- A pool never leaves pages its parent wrote as a worker's own in the record, also not while its workers leave one after another. (A pool the memory rule
  gives a single worker still does, as before: BAKE.106.)
- The record holds what a worker copied from its parent up to its last count. A pool that lives under a second or two can note too little, a longer one
  misses its last one or two seconds; new memory of the worker's own is always in it.
- A collection in a pool's worker copies nothing of the parent's heap.
- A pool's values are the same for any worker count, as before. No step is redone because of this change.

## Validation

`test_piece_runner`, `test_runner_reads`.

## Decisions and evidence

Measured 2026-12-21 on the test machine without a bake, at load 11 to 20.

- The grading pool on 2,500 real way positions, parent 800 MB, 4 workers: 11.57 ms an item before, 0.35 after, 0.28 with no reading at all. The noted
  peak is 8 MB before and after.
- 2,000 tasks that build small objects, parent 800 MB, 4 workers: 12.9 s before, 1.95 with the cheap count alone, 0.91 with both. A worker's own memory
  287 MB before, 287 with the cheap count (the same peak noted), 4 MB with both.
- One worker making 8 million small objects under an 890 MB heap: 29.0 s and 340 MB of its own as it was, 8.4 s and 2 MB frozen.
- The planes tiles and side land fork from the same process: 973 MB a worker frozen, 5,737 MB not frozen (`bake-pools/worker-peaks.json`).
- Real bakes the same morning: all 24,526 ways graded in 42 s (repair030) and in 966 s (lip030).

The tests of the record and of the collector fail without their half of the change.

What it costs in a bake (step 5's `clock join` line, `side_land.apply`, 2026-12-21): 965, 980 and 1,023 s in the three bakes that graded all 24,526 ways, 32 s
in the one that read them back. The record's 5,737 MB lets one worker in, and 24,526 walks over that much memory are those 1,000 seconds.

The review (2026-12-22, a fresh reviewer, `<storage>/bake-review-1221/checks/review/REVIEW-165-166.md`):
- It found a fault in the first commit (16db625f51): the count at a worker's end took pages the parent had written for the last worker's own, 306 MB where
  nobody had written any, by chance in 37 of 100 pools of 12 workers. The second commit (99e80a7f6d) takes that count out. None of 140 such pools shows it
  since, and a test holds it (it fails on the first commit).
- No pool of the bake is left with too small a number by that: pools under two seconds stay under their floors even when counted exactly.
- Two older faults of the same count are BAKE.106: a pool of one worker, and pages swapped out while the pool runs.

For the coordinator: the record keeps the largest number ever seen, so side_land stays at one worker until BAKE.106. Do not delete entries by hand, above all
not edges, frame_storeys and rooms: their numbers stand three to five times over their floors.

## Independent review 2026-12-22 · 99e80a7f6d · a fresh review agent (REVIEW-165-166)

- reviewer: a fresh review agent (REVIEW-165-166)
- day: 2026-12-22
- sha: 99e80a7f6d
- verdict: land
- check: test_piece_runner.py, test_runner_reads.py
- measured: the count of a worker's pages: 11.57 ms an item before, 0.35 ms after
- remaining: side_land's seconds in a real bake; a pool of one worker still notes its parent's pages (PERF.171)
- source: <storage>/bake-review-1221/checks/review/REVIEW-165-166.md: land with the repair and two small conditions, both met in 99e80a7f6d and the ticket
- recorded_by: 2745cdd2-aab8-5221-8987-7075e448bfa1

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
