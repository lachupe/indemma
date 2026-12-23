---
id: "FIX.1516"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"test": "tests/test_step_folders.py: a failed step with an early FAIL line has it in the runner's message"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_step_folders"
deep_check: "the next red package's land.log"
stage: "in-progress"
branch: "fix/1516-failed-checks-named-b-1223"
worktree: "mume3d-bf-land"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-land", "branch": "fix/1516-failed-checks-named-b-1223", "started": "2026-12-23T17:07:57Z"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "a worker led by the Bugfixing session"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "aa19513cbdca", "verdict": "land", "check": ["test_step_folders.py", "test_land_package.py"], "source": "<storage>/topics/bugfixing-1223/review-land.md; review started by the Bugfixing session, which led the builder", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
---

# FIX.1516 — A failed verify step shows only its last lines in the package log, so a second red is missed
## Goal and scope

Request: the user, 2026-12-21: "Review all tests in the project ... Since bake does so much - does it make sense to test more in a prebake?". Found by the Tests session in the red of bake1300, 2026-12-22.
Outcome: when a judging step (3y, 7y, 7sy, 7ky, 8y, 10) fails, the bake's output and the package's land.log name every check that failed, not the end of the step's log.
Depends on: none.
Constraints: ADR 0149 (a rule check stops the bake); no check changes.

Fact and owner: none

## Acceptance

- A step with failed checks at its first and at its last line: the runner's message and land.log hold both FAIL lines and their number.
- A step that dies without a FAIL line shows the end of its log, as today.
- The package's end message says how many checks failed.

## Validation

`tests/test_step_folders.py`: a made-up step whose log has a FAIL line followed by more lines than the tail shows.

## Decisions and evidence

- bake1300, 2026-12-22 12:52: 7y failed on four checks (log lines 1, 49, 136 and 160 of 176). land.log printed the last 40 lines or so, with one of them. The coordinator read "only red of 31", mended that one and started the package again at 13:13. Tests read the whole log at 13:31; the run was held at 13:34, before its bake. Unseen, it would have cost a second full run, about an hour.
- The place: the runner that prints "FAILED (exit ...); the end of its log" (`bake/step_folders.py`, `bake/release.sh`).

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: nothing
Validation: none
Next action: any bake or tests worker; small
Blockers / unverified: none

## Note 2026-12-23

Read at 240a21927b on 2026-12-23 (nothing run): step() in bake/release.sh prints only tail -n 25 of the failed step's step.log; the whole log is kept, so only the printing has to change.

## Independent review 2026-12-23 · aa19513cbdca · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: aa19513cbdca
- verdict: land
- check: test_step_folders.py, test_land_package.py
- source: <storage>/topics/bugfixing-1223/review-land.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
