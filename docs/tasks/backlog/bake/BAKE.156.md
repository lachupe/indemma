---
id: "BAKE.156"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "Bake workers"
verification: {"measurement": "windows solved in step 5 of the next normal bake when no height input moved: 0 of 33, against 33 of 33 today, with every height byte-equal"}
topic_plan: "self"
fast_check: "tests/test_warm_read_back.py, tests/test_solve_regions.py, tests/test_story_cache.py"
deep_check: "old against new bit for bit on the last landing's inputs, rehearsal bake, next normal bake"
stage: "in-progress"
branch: "perf/bake-156-window-problem-1222"
worktree: "mume3d-bake156"
assignment: {"session": "1708b84f-ec70-4bdd-97e1-36ae2ff2e0e8", "name": "Bake workers", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-bake156", "branch": "perf/bake-156-window-problem-1222", "started": "2026-12-22T10:53:51Z"}
implementers: ["1708b84f-ec70-4bdd-97e1-36ae2ff2e0e8", "Bake workers", "Bake workers (1708b84f)"]
review: {"reviewer": "fresh reviewer started by Bake session d869c508", "model": "Opus or Sonnet (report does not say which)", "day": "2026-12-23", "sha": "1fcabf728c", "verdict": "land", "check": ["test_window_problem.py", "test_window_pieces.py"], "remaining": "digests; moved windows over six landed trees; 0 of 33 windows in a normal bake", "source": "/home/aza/mume/storage/bake-review-1221/checks/morning/REVIEW-GROUP.md", "topic": {}, "recorded_by": "d869c508-761f-535d-9205-e0d6efccbc04"}
---

# BAKE.156 — A height window is solved again although its problem is the same: it hangs on files and on the code that prepares it
## Goal and scope

Request: the user, 2026-12-21: "So, can the step take a change detection protected (cheaply) input, only recalculate what is required. Then check ITSELF what really changed from the LAST bake. And produce an output
for only changed pieces, so that changes to not explode to the whole map?" On 2026-12-22 the user gave the bake to the Bake session: "Take over, decide what you do."

The land step solves the heights of 20,379 rooms in 11 windows and three passes, and keeps each window's result. A kept result is read back only if the values handed to it are equal AND every file its process ever read has the same bytes
(1,311 reads) AND 72 code files are the same, six of them of the sockets. The last two fall in almost every bake: in 25 of the last 37 runs all 11 windows were solved again, 105 to 190 s. On 2026-12-21 five of six bakes solved everything
again and the heights came out byte-equal in all six.

Outcome: a window first prepares its problem (only values, everything the solve takes), and solves only if the digest of the problem or the code of the solve itself moved. No list of files, no code of the preparation in what it hangs on.
The five files that decide today what a window may reuse go. Every height keeps its bytes.

Depends on: BAKE.154. Constraints: ADR 0458 (a step takes what it reads), ADR 0291 (a window's key holds exactly the values its solve takes), ADR 0466 (heights on a 1/1024 grid, every solve starts clean), rules 3.1 to 3.7 of `docs/contracts/bake-rules.md`.
Not part of it: `room_heights()` once a bake instead of three times, the row `5h` (BAKE.153), Arda's key with the place of every room (BAKE.120).

Fact and owner: `bake.height_window_key`, owner today `bake/land/solve_regions.py`; the owner's name follows the code.

## Acceptance

- Heights, story rows and landform rows of all three passes are byte-equal to the old code's on the inputs of the last landing.
- A changed file or changed preparing code that leaves the problem's values equal solves no window; a moved gem bed solves the windows that hold it and no other.
- The solve opens no file and stops when it asks for a room its problem does not hold.
- The log names, for every window solved, the part of its problem that moved.
- The number of windows whose problem really moved between the last six landed trees is written here, so the gain is known before the bake.

## Validation

Named checks: `test_warm_read_back.py`, `test_solve_regions.py`, `test_story_cache.py`.
Old against new on the real inputs, bit for bit, one run each; then the rehearsal bake and the next normal bake (ADR 0524).

## Decisions and evidence

- Study of the step: `<storage>/bake-review-1221/steps/5a-story-solve.md`. Order for the worker: `<storage>/bake-review-1221/checks/bake156/JOB.md`.
- 2026-12-22, Bake session: prepare always, solve on change. The parent prepares the whole map for about 5 s a pass while the windows' processes run, so preparing every window in them should cost nothing (to be measured).
  The other way, keys worked out in the parent beside the solve, was tried in eleven commits from 5 to 14 December and is still all or nothing.

## Handoff / resume

Updated: 2026-12-22 06:58
Commit: none yet
Implemented: nothing
Validation: open
Next action: a worker on the order, after BAKE.154 has its review
Blockers / unverified: the seconds of the preparation in the windows' processes are not measured

## Note 2026-12-22

Carries cut F of BAKE.103 as its first commit (7ff76dbb0e: nobody parses the map only for room ids and keys, the ingest's room pieces hold both), by the Bake session's decision of 2026-12-22: both make step 5 cold, so it is solved cold once. The branch perf/bake-156-window-problem-1222 stands on BAKE.103's tip and lands after it.

## Independent review 2026-12-23 · 1fcabf728c · fresh reviewer started by Bake session d869c508

- reviewer: fresh reviewer started by Bake session d869c508
- model: Opus or Sonnet (report does not say which)
- day: 2026-12-23
- sha: 1fcabf728c
- verdict: land
- check: test_window_problem.py, test_window_pieces.py
- remaining: digests; moved windows over six landed trees; 0 of 33 windows in a normal bake
- source: /home/aza/mume/storage/bake-review-1221/checks/morning/REVIEW-GROUP.md
- recorded_by: d869c508-761f-535d-9205-e0d6efccbc04

## Review notes 2026-12-23 (REVIEW-GROUP.md)

Independent review at 1fcabf728c: LAND, check test_window_problem.py, test_window_pieces.py (recorded). Missing: the digests (not run); moved windows over six landed trees; and the measurement of 0 of 33 windows solved in a normal bake. Source: checks/morning/REVIEW-GROUP.md finding 4 and table.
