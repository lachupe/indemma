---
id: "BAKE.233"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "af654083-97a6-5dbc-ba28-41be259894a9"
verification: {"measurement": "seconds of the part when read back, and equal values"}
topic_plan: "self"
fast_check: "the call cache's tests, tests.test_code_ran, tests/test_bake_recipe.py"
deep_check: "the coarse bodies twice on the kept inputs of a real bake, copied aside"
implementers: ["af654083-97a6-5dbc-ba28-41be259894a9"]
stage: "handed-over"
branch: "perf/bake-233-1227@049326c9dd"
worktree: "mume3d-bake-230"
stage_note: "Ready, needs a bake; wakes all of 7k (about 13-15 min) once, so only into a bake that redoes 7k anyway: nb3 if it stops before 7k ends, else the next cave change. Fresh review LAND (storage/bake-review-1221/review-233.md); landing gate PASSED."
assignment: {"session": "af654083-97a6-5dbc-ba28-41be259894a9", "name": "af654083-97a6-5dbc-ba28-41be259894a9", "machine": "archalpha", "worktree": "mume3d-bake-230", "branch": "perf/bake-233-1227@049326c9dd", "started": "2026-12-27T12:51:57Z"}
---

# BAKE.233 — Step 5 works out the coarse land bodies for 22 seconds and throws them away: a file it read seems to change while it runs
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: the coarse bodies are kept when they were worked out from unchanged files, so a resumed or following bake reads them back. When a kept call is refused, the log names the file and what changed. Fix the cause at its root for every caller of `bake/shared/call_cache.py kept()`.
Depends on: none.
Constraints: a result is kept only when every file it read still reads the same: that guard stays, it is never loosened to get the time back. One path only.

Fact and owner: none decided.

## Acceptance

- The file that changes is named with proof, and who writes it and when.
- A second run of the same step on the same inputs reads the coarse bodies back; the values are equal to a fresh run's.
- A test makes a file really change during the call: the result is still refused, and the line names the file.

## Validation

Fast: tests of bake/shared/call_cache.py, tests.test_code_ran, tests/test_bake_recipe.py. Deeper: step 5's coarse bodies twice on the kept inputs of a real bake, copied aside.

## Decisions and evidence

step5.log of the bakes of 2026-12-26 23:56 and 2026-12-27 13:00: 'coarse_bodies: not kept (data changed while it ran)', 23.4 and 23.9 s for the part (land_extras, coarse_bodies); 1.6 s when read back (2026-12-27 02:48). At 01:32 the part took 14.3 s and was kept.
Code: `kept()` in bake/shared/call_cache.py compares the sums of the recorded files with `code_ran`'s merged sums after the call.

## Handoff / resume

Updated: 2026-12-27 (Europe/Berlin)
Commit: none; start from origin/main
Implemented: nothing yet
Validation: none
Next action: the Antigravity bake worker measures first, then builds
Blockers / unverified: none

## Note 2026-12-27

Implemented on perf/bake-233-1227 @ 049326c9dd: wrapped call_cache.py cache-machinery I/O in _machinery() (code_ran._MAKING stack) leaving call(), code_ran.hit(), and code_ran._handed() unguarded; refusal log names changed file(s) and reason. Deep check (storage/bake-review-1221/measure_bake_233.txt): cold desolation+coarse_bodies 27.93s kept (376 files, 0 cache refs) -> warm read-back 0.49s (57.0x faster), byte-equal outputs. All Python tests incl. test_call_cache (36/36) and test_code_ran green on arch; rented --landing gate PASSED (exit 0).
