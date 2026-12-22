---
id: "FEAT.636"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_status_workers.py"}
topic_plan: "self"
fast_check: "tests/test_status_workers.py"
deep_check: "tests/test_status_providers.py and live Workers readback"
implementers: ["01a27bd1-c990-7730-b2b5-88691f389d0b"]
landed: "fac779cee465 2026-12-16"
proven: "f9273e419899 2026-12-16 test_status_providers.py,test_status_workers.py"
proof_landing: "fac779cee465 2026-12-16"
review: {"reviewer": "01a27c44-7c4f-7d33-bce9-6315c878f92b", "model": "GPT-6", "day": "2026-12-16", "scope": "12e205c483d123622df48d910cd19b7e58acc1d8158760590d58b60ed8e54aa3", "topic": {}, "checks": {"ticket-1": ["pass", "Live Workers shows capacity and reserve controls. status_worker_ui renders starts, topics and parallel limits by provider with unknown windows handled."], "ticket-2": ["pass", "worker_status counts starts and distinct topics by provider over the window. Fallback, same-topic admission and expiry tests passed."], "ticket-3": ["pass", "Live Workers requires Queue worker on a ticket. choose uses configured Arch providers only."], "fast_check": ["pass", "test_status_workers passed account controls, stale posts and reservation cases."], "deep_check": ["pass", "test_status_providers passed. Live worker settings read back 1 parallel and 20 percent reserve with per-account limits."], "test": ["pass", "Worker tests verified provider fallback and skipping a blocked queue head."], "regression": ["pass", "Reviewed fac779cee4. Limits apply at admission. Existing jobs retain their identifiers and default settings load without allowances."]}}
closed: "2026-12-16"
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

## Independent review 2026-12-16 · fac779cee465 2026-12-16 · GPT-6 · 01a27c44-7c4f-7d33-bce9-6315c878f92b

- ticket-1 pass · Live Workers shows capacity and reserve controls. status_worker_ui renders starts, topics and parallel limits by provider with unknown windows handled.
- ticket-2 pass · worker_status counts starts and distinct topics by provider over the window. Fallback, same-topic admission and expiry tests passed.
- ticket-3 pass · Live Workers requires Queue worker on a ticket. choose uses configured Arch providers only.
- fast_check pass · test_status_workers passed account controls, stale posts and reservation cases.
- deep_check pass · test_status_providers passed. Live worker settings read back 1 parallel and 20 percent reserve with per-account limits.
- test pass · Worker tests verified provider fallback and skipping a blocked queue head.
- regression pass · Reviewed fac779cee4. Limits apply at admission. Existing jobs retain their identifiers and default settings load without allowances.
