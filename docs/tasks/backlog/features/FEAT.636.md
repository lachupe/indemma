---
id: "FEAT.636"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_status_workers.py"}
topic_plan: "self"
fast_check: "tests/test_status_workers.py"
deep_check: "tests/test_status_providers.py and live Workers readback"
implementers: ["01a27bd1-c990-7730-b2b5-88691f389d0b"]
stage: "gate"
branch: "feat/worker-allowances"
assignment: {"session": "01a27bd1-c990-7730-b2b5-88691f389d0b", "machine": "archalpha", "started": "2026-12-15T23:55:41Z"}
---

# FEAT.636 — Editable account allowances for worker dispatch
## Goal and scope

Request: User, 2026-12-16, “how many sessions or topics to start, how many parallel workers to run, sort of, per account.” Show remaining five-hour and weekly quota. Work Claude is manual on the laptop.
Outcome: Editable allowances and usage on Workers, explicit queue guidance and enforcement on Arch.
Depends on: none
Constraints: ADR 0368 keeps authorizations, routing and account usage separate.

Fact and owner: status.worker_run, tools/status_workers.py:locked

## Acceptance

- Show available quota and resets or unknown, plus editable parallel, starts, distinct topic and reserve limits for each Arch profile.
- Enforce limits across tickets, skip unavailable profiles and allow additional work on a permitted topic. Preserve active runs and pre-existing settings.
- Explain explicit queue authorization. No automatic laptop dispatch.

## Validation

tests/test_status_workers.py and tests/test_status_providers.py exercise the local controller and profile readings. Check the served Workers section after rollout.

## Decisions and evidence

Use a rolling five hours for starts and topics, matching the existing worker budget. Manual sessions share provider usage. ADR 0388.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: feat/worker-allowances
Implemented: Worker limits and controls
Validation: See branch gate
Next action: Independent review and rollout
Blockers / unverified: Live starts intentionally excluded
