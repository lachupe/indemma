---
id: "FIX.1045"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1045 — test_status_messages: teardown rmtree races a git process in the temp store (Directory not empty on .git)
## Goal and scope

`tests/test_status_messages.py` fails now and then in a gate with an error in teardown: `TemporaryDirectory` cleanup
raises `OSError: [Errno 39] Directory not empty: '<storage>/tmp/tmpXXXX/store/.git'`. All 9 tests pass and the error
comes after them. Seen once on 2026-12-10 (gate of `perf/62-producer-unused-inputs`, PYTHON_JOBS=6); it passed on main
and 3/3 times alone. Likely cause, unproven: a git process started by the store's commits (auto gc or maintenance,
detached) still writes into `.git` while the directory is removed. Owned path: the test's store setup.

Fact and owner: none (test harness).

## Acceptance

- The temp store's git never leaves a process behind (auto gc and maintenance off in the store the test makes, or the
  writer waited for), so cleanup cannot race it.

## Validation

`python3 -m unittest tests.test_status_messages` in a loop under load (PYTHON_JOBS=6 alongside), no teardown error.

## Decisions and evidence

Gate log of the one failure: `<storage>/tmp/indemma-gate-240411/python`.

## Handoff / resume

Updated: 2026-12-10
Commit: none
Implemented: nothing
Validation: none
Next action: confirm the leftover writer (list the processes at teardown), then switch it off in the test's store.
Blockers / unverified: the cause is a guess.
