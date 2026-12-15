---
id: "FIX.1169"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "The original clear sequence permits an otherwise eligible ticket and retains all real holds."}
topic_plan: "self"
fast_check: "Run test_status_workers.py for clear, real hold and event ordering."
deep_check: "Exercise task_index stage none through a disposable board and check eligibility plus rejection of held records."
implementers: ["01a278c6-5c3a-7ee2-9d43-c60a0f84d0cf"]
landed: "51dcb03f1fd9 2026-12-15"
proven: "793362a84e55 2026-12-15 test_status_reconcile.py,test_status_workers.py,test_task_index.py"
proof_landing: "51dcb03f1fd9 2026-12-15"
stage: "live"
branch: "feat/reconcile-dec15"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FIX.1169"
---

# FIX.1169 — Worker queue treats a cleared ticket stage as active
## Goal and scope

The 2026-12-15 ownership audit found 37 open, unassigned tickets that the worker queue would refuse
after their inactive stages were cleared. The coordinator confirmed the defect on `07ff351cad` and
requested a regression covering clears and real holds. See ADRs 0306, 0366 and 0368.

`tools/task_index.py stage ID none` removes the record's stage and branch and emits a stage event
with the literal value `none`. In `tools/status_workers.py`, `eligible` treats that value as an active
stage. Keep the ticket record authoritative and interpret existing board history consistently.
Queue eligibility alone grants no permission to start a worker.

Keep the eligibility decision in `tools/status_workers.py:eligible` for both queueing and dispatch.

## Acceptance

- An open, unassigned record without a branch is eligible after its latest stage event clears fixing.
  Existing event history works without a second status write.
- A later active stage for that ticket blocks admission. A clear for another ticket changes nothing.
- Preserve real holds, ownership, explicit dependencies, covered cases, questions and current branch checks.
  A clear must never authorize a worker or supersede an independent hold.
- Exercise the actual stage command and queue check in an isolated fixture. Leave the live board,
  assignment queue and service settings untouched.

## Validation

test_status_workers.py, test_status_reconcile.py and test_task_index.py

## Reproduction 2026-12-15

With the open FIX.1 fixture in test_status_workers.py, compare these event sequences for FIX.1.

| Ordered events | Expected admission |
|---|---|
| fixing, none | Allowed |
| fixing, none, gate | Blocked |
| fixing, then none for FIX.2 | Blocked |
| none with a blocked record or active owner | Blocked |

The first case returned “Board reports an active stage or hold”. Both fixing and gate were correctly
refused in isolation. During the audit, republishing the unchanged open status removed the false
hold for 37 records. No job was queued. Correct the reader and test the original sequence.

## Verification

The isolated CLI sequence now admits the cleared ticket. The worker tests reject a later gate,
another ticket's clear, explicit ownership, holds, dependencies and independent status blocks.
No worker was dispatched for this check.
