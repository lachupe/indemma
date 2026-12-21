---
id: "PERF.165"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "mume-18"
verification: {"measurement": "In the next cold bake side_land's pool takes under 2 ms a way and its workers hold far less than 5,737 MB each"}
topic_plan: "self"
fast_check: "test_piece_runner: the count's share of the time, the record of a short pool, a collection in a worker; test_runner_reads"
deep_check: "The worker peaks and the pools' seconds of the next cold bake against bake-pools/worker-peaks.json and the ticket's figures"
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "mume-18"]
stage: "in-progress"
branch: "perf/bake-slow-spots-1221"
worktree: "mume3d-bakeslow"
assignment: {"session": "2745cdd2-aab8-5221-8987-7075e448bfa1", "name": "mume-18", "machine": "archalpha", "worktree": "mume3d-bakeslow", "branch": "perf/bake-slow-spots-1221", "started": "2026-12-21T22:16:02Z"}
---

# PERF.165 — Bake pools: every task paid for a walk over its worker's whole memory, and every worker copied its parent's heap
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
Depends on: none. Related: PERF.2 (one memory rule for the pools), PERF.77, PERF.110, PERF.151 (the study of the single-core steps).
Constraints: ADR 0324 (the runner decides no output), ADR 0140 (workers do not bake).

Fact and owner: none decided; the memory rule stays `pool_size.workers_for()`.

## Acceptance

- The count of a worker's pages takes at most COUNT_SHARE of the time between two counts, whatever the length of its tasks.
- The peak a pool leaves in the record holds what its workers copied up to their end, also when the pool lives under a second.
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

Both new tests of the record and of the collector fail without their half of the change.

For the coordinator, after the next cold bake: the record keeps the largest peak ever seen (edges 4,465 MB, side_land 5,737), so the pools stay sized
for the old memory. Compare the new bake's peaks with it before lowering any entry; never delete the file blindly, the floors are lower than some
real peaks were.
