---
id: "FIX.1170"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Scratch failures stay local across both entry points and genuine alerts still reach the configured board"}
topic_plan: "docs/plan/fast-loop-tests.md"
fast_check: "Trigger a direct scratch gate failure with a disposable parent board and check for zero parent writes"
deep_check: "Compare direct and runner entry points, nested landing processes and real notification deduplication on disposable stores"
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

## Handoff / resume

Filed 2026-12-15. Reproduce the alert against a disposable parent board first. The direct entry points remain unverified.
