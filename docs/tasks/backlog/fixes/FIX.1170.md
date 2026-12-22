---
id: "FIX.1170"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Scratch failures stay local across both entry points and genuine alerts still reach the configured board"}
topic_plan: "docs/plan/fast-loop-tests.md"
fast_check: "Trigger a direct scratch gate failure with a disposable parent board and check for zero parent writes"
deep_check: "Compare direct and runner entry points, nested landing processes and real notification deduplication on disposable stores"
landed: "f9ad1e03142c 2026-12-19"
implementers: ["FIX.1189 + FIX.1170 session (c75224d1-dc25-47c7-b0c4-9944f29bac88)"]
review: {"reviewer": "Orga reviewer subsession 2026-12-22 (Claude)", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "f9ad1e0314", "verdict": "land", "check": ["test_quick_gate_gate.py", "test_landing.py"], "source": "<storage>/orga-audit-1221/review-30.md", "landed": "f9ad1e03142c 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1170 — Keep direct scratch gate and landing tests off the live status board
## Goal and scope

On 2026-12-15 the coordinator reported false main alerts from scratch gate tests with live board settings
(message `65ab537338bd`). The user asked to track the follow-up under [goal 4](../../../plan/goals.md).
Protect direct test runs, including their subprocesses. Preserve real project notifications under ADRs 0366 and 0368.

[FIX.1167](FIX.1167.md) isolated child processes launched by `tools/py_tests.sh`. Direct unittest runs
can bypass that runner. Check the fixture environments in `tests/quick_gate_support.py` and
`tests/test_landing.py`, including the board path and session identity. Keep the existing runner protection.
The fixture owns its temporary environment. `tools/gate_results.py` owns real main alerts.

## Acceptance

- A simulated main failure still produces the expected local failure record in a direct test run.
- A configured parent board receives no events, coordinator triggers or identity changes from a scratch run, including through nested processes.
- The same isolation holds through the Python runner. A real project failure still notifies once until green.

## Validation

Use `test_quick_gate_gate.py` and `test_landing.py` with a disposable parent board and a separate scratch
repository. Run the same failure directly and through the runner. Compare the parent event store and triggers
before and after. Exercise the positive notification path with `test_gate_results.py` and the runner with
`test_py_tests.py`. Use temporary stores for both sides.

Named checks: tests/test_quick_gate_gate.py and tests/test_landing.py run directly leave a configured parent board with no events, triggers or identity changes; tests/test_gate_results.py keeps the positive notification path.

## Decisions and evidence

The earlier runner fix landed in `677e43bdc576`. The gate fixture still copies the caller's environment
with a filter that leaves the board path intact. The landing fixture also copies the environment.
The coordinator's report establishes the symptom. Confirm the invocation that reproduces it before changing code.

Reproduced 2026-12-19 on the test machine at origin/main 12b86993ed with a disposable parent board
(INDEMMA_STATUS_REPO, INDEMMA_SESSION_ID, INDEMMA_SESSION_NAME, INDEMMA_MACHINE, INDEMMA_SESSIONS_DIR set): a direct
`python3 -m unittest tests.test_quick_gate_gate` wrote 39 commits (37 `gate` events under the parent session id and two
false "MAIN IS RED" messages); `tests.test_landing` wrote 38 (37 `landed` events, one message). Cause: both fixtures
copied the caller's environment, so `status_store.live()` saw the board. Fix: `status_store.BOARD_ENV` is the one list,
`status_store.scratch_env` strips it and gives the fixture its own sessions folder; tools/py_tests.sh reads the same list.
After: both direct runs leave the parent board with 0 commits.

## Handoff / resume

Updated: 2026-12-19 CET
Commit: claude/fix-1189-1170-landing-tools-edd37c @ 0f11600603cd2cef7a4e7a6d01974ce4d25f2868
Implemented: one board/identity list and scratch_env in tools/status_store.py; quick_gate_support, test_landing and
test_handover_check use it; py_tests.sh reads it. A test in test_quick_gate_gate and in test_landing runs the scratch case
directly with a configured parent board and checks it stays untouched.
Validation: direct runs before/after above; tools/py_tests.sh over test_quick_gate_gate, test_landing, test_py_tests,
test_gate_results (the real alarm path, unchanged) and 6 more modules passed.
Next action: land (merged origin/main 32c4f26a24 (facts.py merge), facts check and gate PASSED on the test machine; handover_check ok; fresh review PASS WITH NITS, no blocker).
Blockers / unverified: other test modules that copy os.environ and run board-writing tools were not audited (only the
named fixtures and test_handover_check); `task_index.py route/stage FIX.1170` refuses its topic_plan because
verification_routes.requirements resolves docs/plan through the records link (outside docs/), so the stage is still fixing.

## Independent review 2026-12-22 · f9ad1e0314 · Orga reviewer subsession 2026-12-22 (Claude)

- reviewer: Orga reviewer subsession 2026-12-22 (Claude)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: f9ad1e0314
- verdict: land
- check: test_quick_gate_gate.py, test_landing.py
- source: <storage>/orga-audit-1221/review-30.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
