---
id: "BAKE.198"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "the next bakes' pool lines show each pool sized by its measured need"}
topic_plan: "self"
fast_check: "tests/test_side_frames_pool.py, tests/test_piece_runner.py"
deep_check: "pool lines of the next two bakes"
implementers: ["Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "13ce3a38a3f7 2026-12-26"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.198 — Bake pools: storeys, surface tiles, planes tiles and cave shells run on 2-3 of 12 threads, because of old one-off memory peaks and a 10 GB reserve
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: a bake pool gets as many workers as today's memory need allows. A number from one old run no longer holds it at two.
Depends on: none. Related: BAKE.106 (the numbers that may fall), PERF.2 (the ledger of promises).
Constraints: ADR 0324 (the worker count decides no output). Memory safety first: this machine ran out of memory on 2026-11-07 and 2026-12-01.

Fact and owner: the memory rule stays `pool_size.workers_for()`.

## Acceptance

- frame_storeys and surface_tiles are sized by their last three full runs, not by the largest run ever.
- The world's own storeys, a few large jobs, have a name and a number of their own, so they cannot be hidden by the frames' many small ones.
- The cave shells keep the common reserve of 3 GB; a Godot beside a pool is held back by the promise in the slot ledger.
- surface_tiles keeps a floor of 1,500 MB: runs that mostly read tiles back do not show what a solved tile needs.
- No output changes.

## Validation

Fast: tests/test_piece_runner.py, tests/test_runner_reads.py, tests/test_cave_shell.py, tests/test_bake_rules_page.py.
Deeper: the pools' own lines in the logs of the next two bakes (workers, seconds, a worker's peak).

## Decisions and evidence

From the step logs of 2026-12-25, all on a machine with 12 threads:

| Pool | Charged by | A worker took | Workers and seconds, 08:15 | Workers and seconds, 12:41 |
|---|---|---|---|---|
| cave_shell (7k) | 1,472 MB and 10 GB kept free | 1,106 MB | 6, 111 s | 3, 267 s |
| planes_tiles (5) | floor of 1,700 MB | 687 MB | not solved | 3, 104 s |
| frame_storeys (7s) | 2,745 MB | 379 MB | 5, 25 s | 2, 73 s |
| surface_tiles (5) | 3,173 MB | 675 MB | 4, 3 s | 2, 61 s |

Not changed: planes_tiles. Beside its tiles run up to as many processes that make windows ahead, and their memory is not measured.
The first bake after landing gives frame_storeys and surface_tiles two workers, by the rule of BAKE.106; the second has the numbers.
Steps 7s and 7k run once more because their code changed.

## Handoff / resume

Updated: 2026-12-25 (Europe/Berlin)
Commit: perf/198-pool-workers-1225 @ 8ced681754c7cbd0ed54cb2f57901fc4bb352db2
Implemented: all but the planes tiles
Validation: the fast tests pass; test_bake_folders fails in the worktree for lack of the model files
Review: independent, 2026-12-25, land after fixes; both fixes are in (the floor of surface_tiles, a test for the split pool name)
Next action: the coordinator lands it; then read the pools' lines of the next two bakes
Blockers / unverified: no bake measured

## After nb2256

Landed with nb2256; the package log kept no pool lines. Read them from the coming bake (nb1226).

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
