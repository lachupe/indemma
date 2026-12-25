---
id: "BAKE.199"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.199 — Planes tiles: 3 of 12 threads at a charge of 1,700 MB, while the processes that make their windows are charged to nobody
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: the planes tiles of step 5 get the workers their real need allows, and the processes that make their windows ahead are sized and promised too.
Depends on: BAKE.198 (the same file; the branch stands on it).
Constraints: ADR 0324 (the worker count decides no output). Memory safety first.

Fact and owner: the memory rule stays `pool_size.workers_for()`.

## Acceptance

- A tile worker is charged 1,000 MB, or what one was measured to take with the margin where that is more.
- The windows' processes are a pool of their own (`planes_windows`): sized by the memory left beside the tiles, measured, and named in the log.
- Both share one promise in the slot ledger, for a promise counts what all of the process's descendants hold.
- No output changes.

## Validation

Fast: tests/test_planes_tiles.py, tests/test_piece_runner.py, tests/test_runner_reads.py, tests/test_planes_keep.py.
Deeper: the two pools' lines in step 5's log of the next two bakes.

## Decisions and evidence

Logs of 2026-12-25: 3 workers 104.1 s, 6 workers 64.8 s; a worker took 687 and 662 MB at most.
Before, up to one window process fewer than the tiles ran uncharged. Their memory was never measured, so they start at the common charge of 1,000 MB.

## Handoff / resume

Updated: 2026-12-25 (Europe/Berlin)
Commit: perf/199-planes-windows-1225 @ 5decae4a1aceca104a2361a62badd6eebc4686f9
Implemented: all
Validation: the fast tests pass on this commit's code
Next action: independent review, then hand over
Blockers / unverified: no bake measured; the windows' memory is not known yet
