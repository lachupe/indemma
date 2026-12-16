---
id: "FEAT.638"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_status_workers.py"}
topic_plan: "self"
fast_check: "tests/test_status_workers.py"
deep_check: "Live worker control readback"
implementers: ["01a27bd1-c990-7730-b2b5-88691f389d0b"]
stage: "gate"
branch: "feat/optional-worker-budget"
assignment: {"session": "01a27bd1-c990-7730-b2b5-88691f389d0b", "machine": "archalpha", "started": "2026-12-16T00:14:34Z"}
---

# FEAT.638 — Make managed worker token caps opt-in
## Goal and scope

Request: User, 2026-12-16, “I'd like to get rid of the 5 hour token limit, or rather set default to no limit”
Outcome: Default to no local token cap for admission or execution. Keep finite settings selectable.
Depends on: FEAT.637
Constraints: ADR 0368, 0388. Preserve provider, queue, timeout, parallel and account controls.

Fact and owner: status.worker_run, tools/status_workers.py:locked

## Acceptance

- No local token limit by default including in the runner. The board distinguishes No limit from paused.
- Meter reported tokens, retain finite budgets and honor them if reactivated.

## Validation

tests/test_status_workers.py checks default, finite mode, accounting, display and runtime limit decisions. Verify the served board after deployment.

## Decisions and evidence

ADR 0389. Set the current Arch ledger to unlimited after the controller upgrade.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: feat/optional-worker-budget
Implemented: Optional worker token budget
Validation: See branch gate
Next action: Independent review and rollout
Blockers / unverified: No live paid runs
