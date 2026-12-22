---
id: "FIX.1216"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_dirty StoppedRun passes reliably without lock-vs-reap race"}
topic_plan: "self"
fast_check: "tests/test_dirty.py run 50 times"
deep_check: "none: test-only"
landed: "750efaf91e88 2026-12-20"
proven: "f1d77c4d962c 2026-12-20 test_dirty.py"
proof_landing: "750efaf91e88 2026-12-20"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer 017372b0 (Antigravity subagent)", "day": "2026-12-20", "sha": "750efaf91e", "verdict": "land", "check": ["test_dirty.py"], "source": "reviewer's own transcript, Antigravity session 017372b0 (verdict PASS); it judged the diff of 750efaf91e, compared line by line on 2026-12-22", "landed": "750efaf91e88 2026-12-20", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1216 — test_dirty StoppedRun checks that a killed runner ended right after taking its lock, which can be before the process shows as ended
## Goal and scope

Request: found in a gate of FIX.1210 (fix/1210-spool-race-1217, 2026-12-17); the Coordinator asked for a ticket (board 0b96e3fde5a1).
Outcome: tests/test_dirty.py StoppedRun test_a_runner_killed_hard_ends_its_step_which_holds_the_lock_till_it_ended
failed once at assertTrue(_ended(step)): the test takes the lock and at once checks that the runner process ended, but the
kernel frees the lock when the process's files close, just before the process shows as ended. The test waits for the real
end (reaps the process or polls until it is gone) instead of reading it at the instant the lock frees. Out of scope: the
locking code itself, unless the check shows the product reads the same race.
Depends on: none
Constraints: ADR 0378/0409 (gates); never turn a timeout into a pass.

Fact and owner: none (test only).

## Acceptance

- The test passes 200 runs, 8 at a time, on arch while a bake runs.
- If the product code (`_ended`) has the same race for its real callers, that is fixed there instead and named here.

## Validation

- `tests/test_dirty.py`

Fast: tests/test_dirty.py run repeatedly in parallel. Deep: none, test-only.

## Decisions and evidence

- Gate log with the failure: storage/tmp/gate-spool-1217.log; the same tip passed alone 27/27 and the second gate.

## Handoff / resume

Updated: 2026-12-17 (CET)
Commit: ticket only (records/flaky-dirty-1217)
Implemented: nothing yet
Validation: none
Next action: an owner checks whether _ended's callers share the race, then fixes the test or the code
Blockers / unverified: none

## Independent review

Reviewer: fresh reviewer 017372b0, 2026-12-20. Handed over at 750efaf91e; the message names no separate SHA for the review. That is the landed commit. Verdict: PASS. Original: status board, message 92460959ead9, from agy-ca702afd.

## Independent review 2026-12-20 · 750efaf91e · fresh reviewer 017372b0 (Antigravity subagent)

- reviewer: fresh reviewer 017372b0 (Antigravity subagent)
- day: 2026-12-20
- sha: 750efaf91e
- verdict: land
- check: test_dirty.py
- source: reviewer's own transcript, Antigravity session 017372b0 (verdict PASS); it judged the diff of 750efaf91e, compared line by line on 2026-12-22
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
