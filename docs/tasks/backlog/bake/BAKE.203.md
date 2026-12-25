---
id: "BAKE.203"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.203 — The verify steps of the land and the pieces take 41 and 28 seconds, mostly on one core
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: 7y (`bake.tools.verify --stage=land`) at most 20 s and 8y (`--stage=pieces`) at most 14 s. Every check stays and says the same words.
How: time each check of `bake/verification/checks.py` and write the table into the ticket. Then files read or unpacked by several checks are read once, slow loops over points become array work, and only
then independent checks run side by side, their lines printed in today's order.
Not here: which checks exist, their limits, the bake's stop at a red check (BAKE.173), the order of the steps (BAKE.200, being built).
Acceptance beside the lines below: a planted fault for each check that was rewritten, red before and after.
Constraints: docs/contracts/bake-rules.md, ADR 0324.

Fact and owner: none changes.

## Acceptance

- The step's output is byte for byte the same with 1, 4 and 12 workers, and the same as before the change: every piece and file it writes, compared over the whole map.
- Seconds before and after: wall and processor time, each three times on the same machine, the before figure measured there first.
- No new cache, no recording layer, no comment in code; memory only through `bake/shared/pool_size.py`.

## Validation

Fast: the step's own test modules, tests/test_piece_runner.py, tests/test_bake_recipe.py, tests/test_file_sizes.py, `python3 tools/ruff_check.py check`.
Deeper: the whole step run alone before and after on a copy of the piece store (`MUME_BAKE_STORE` names the copy; never write into the real store). No release bake. Then one independent review (the Bake session starts it).

## Decisions and evidence

Seconds from the step logs and landing logs of the bakes of 2026-12-24 and 2026-12-25.

## Handoff / resume

Updated: 2026-12-25 (Europe/Berlin)
Commit: none yet
Implemented: nothing yet
Validation: none
Next action: the board session "Bake worker" builds it
Blockers / unverified: none

## Note 2026-12-25

Branch perf/bake-203-1225 @ 9c1a341b9557c8354730d84458739ea323ebcdce (base 5369099a27). Per-check timing table & 8/8 planted-fault proofs: <storage>/bake-review-1221/bake-203-profile.md. 1-core nice -n 10 timings on arch (3 runs): 7y wall 61.71/58.76/110.73s (med 61.71s) -> 39.56/40.31/66.94s (med 40.31s, -34.7%; CPU 58.24 -> 38.17s, -34.5%); 8y wall 51.01/42.33/50.14s (med 50.14s) -> 42.79/28.59/22.73s (med 28.59s, -43.0%; CPU 41.92 -> 24.40s, -41.8%). Byte-for-byte parity: 7y stdout 19,532 B identical, 312/312 verify.sheet.window identical, 35/35 records+out identical; 8y stdout 2,412 B identical, 8/8 verify_pieces_verdict identical; 1 vs 4 worker determinism tested in test_verify_pieces; 4/12 worker full-map wall timings deferred while 0.4.0 runs.

## Note 2026-12-25, review

Independent review of 9c1a341b95: land after fixes (<storage>/bake-review-1221/review-203.md). Wall seconds, one run each, on a machine in light use: 7y 57.3 before, 29.8 with one worker, 19.2 with 4, 27.6 with 12;
8y 32.9, 17.9, 10.5 and 11.5. The output is equal. Two faults to fix: a shared loader does not record room_land.json.gz, so a stale verdict is kept; a check that crashes in a worker takes the finished checks' lines with it.
Sent back to the bake worker.
