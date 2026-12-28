---
id: "BAKE.199"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "the next bake makes the planes tiles and their windows in one shared pool, faster than step 5's former tiles"}
topic_plan: "self"
fast_check: "tests/test_planes_tiles.py, tests/test_planes_keep.py, tests/test_piece_runner.py"
deep_check: "next bake that runs step 5"
implementers: ["Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "13ce3a38a3f7 2026-12-26"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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
- The processes that fit are shared out between tiles and windows (`planes_windows`), a third for windows, none where fewer than three fit. The windows' peak is in the log, and in the record where two or more ran.
- No window is made for a tile that already started, and none once the tiles are done: the stage never waits for windows nobody needs.
- Both share one promise in the slot ledger, for a promise counts what all of the process's descendants hold.
- No output changes.

## Validation

Fast: tests/test_planes_tiles.py, tests/test_piece_runner.py, tests/test_runner_reads.py, tests/test_planes_keep.py.
Deeper: the two pools' lines in step 5's log of the next two bakes.

## Decisions and evidence

Logs of 2026-12-25: 3 workers 104.1 s, 6 workers 64.8 s; a worker took 687 and 662 MB at most. The record holds 973 MB as the most ever, so a release charges 1,119 MB.
Before, up to one window process fewer than the tiles ran uncharged. Their memory was never measured, so they start at the common charge of 1,000 MB.

## Handoff / resume

Updated: 2026-12-25 (Europe/Berlin)
Commit: perf/199-planes-windows-1225 @ 6be093dfba62d6aa8b72c0966d60099ec766d7f1
Implemented: all
Validation: the fast tests pass on this commit's code
Review: independent, 2026-12-25, land after fixes. Its main finding: windows made one by one would have outlasted the tiles; fixed as above, with the swap count of the windows' parent. The fixes themselves had no second review.
Wakes: step 5 and all 193 kept tiles, once (its code changed)
Next action: the coordinator lands it; then read the two pools' lines of the next two bakes
Blockers / unverified: no bake measured; the windows' memory is not known yet

## After nb2256

Landed with nb2256; the package log kept no pool lines. Read them from the coming bake (nb1226). Step 5 took 559 s in that full bake.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
