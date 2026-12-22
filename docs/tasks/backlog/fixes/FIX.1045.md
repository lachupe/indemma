---
id: "FIX.1045"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "1ada065ba34e 2026-12-10"
proven: "26e6b84f4c7c 2026-12-10 test_status_messages.py"
closed: "2026-12-10"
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
Implemented: Temporary Git stores share a setup helper in `tests/git_store_support.py` that disables automatic
maintenance and GC in fixture checkouts and their bare remotes. The status store skips detached sync when it has no
`origin`, so that worker cannot recreate `.git/status.lock` during cleanup. The regression test checks that a
local status store still commits the event without starting a background process.
Validation: Git Trace2 showed six `git maintenance run --auto --quiet --detach` child invocations before the fix and
zero afterward. A regression test confirmed the detached sync launch before the fix. All 20 pytest runs of
`test_status_messages.py` passed with six concurrent workers. Both status modules passed under unittest. The broader
isolated Python run passed 196 tests, and the world-record test skipped with the isolated store passed separately.
Next action: commit the worktree on `fix/1045-store-git-race` with `Fixes: FIX.1045` and hand it over for landing.
Blockers / unverified: The exact interleaving from the original gate failure remains unobserved. Three unrelated
status-page HTTP tests require loopback sockets, which the sandbox blocks.
