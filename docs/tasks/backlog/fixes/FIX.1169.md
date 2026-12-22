---
id: "FIX.1169"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "The original clear sequence permits an otherwise eligible ticket and retains all real holds."}
topic_plan: "self"
fast_check: "Run test_status_workers.py for clear, real hold and event ordering."
deep_check: "Exercise task_index stage none through a disposable board and check eligibility plus rejection of held records."
implementers: ["01a278c6-5c3a-7ee2-9d43-c60a0f84d0cf"]
landed: "6f21639628fc 2026-12-15"
proven: "07e6ecf43a01 2026-12-15 test_status_reconcile.py,test_status_workers.py,test_task_index.py"
proof_landing: "6f21639628fc 2026-12-15"
review: {"reviewer": "01a27afd-7efd-7820-9162-336a9f2ef99a", "model": "gpt-6.3-astra", "day": "2026-12-15", "scope": "f69d6006b2e304be0fca91a56301dc8f3e9afd7be49d36f4d346abccda670b74", "topic": {}, "checks": {"ticket-1": ["pass", "In test_real_stage_clear_and_hold_in_isolated_board the CLI ran fixing then none. eligible admitted the open record without another status write. The legacy event pair also passed."], "ticket-2": ["pass", "test_clear_is_ticket_specific_and_preserves_independent_holds refused admission after a later gate or a clear on another ticket."], "ticket-3": ["pass", "Both stale-checkout tests retained the current assignee. test_status_workers rejected independent status and handover holds, owners, branches, dependencies, covered cases and questions. A withdrawn request still failed authorization."], "ticket-4": ["pass", "The Service fixture used temporary Git repositories and a private state store. The actual stage CLI and board_at supplied the admission check. The live queue and settings stayed untouched."], "fast_check": ["pass", "test_status_workers passed locally at 0d9776d361, including legacy clears, ordering, real holds and duplicate suppression."], "deep_check": ["pass", "In two temporary checkouts the previous assignee\u2019s gate and clear kept the successor active. Only the successor\u2019s clear admitted the ticket. An independently owned record stayed blocked."], "test": ["pass", "The combined run passed all 156 tests including test_task_index, test_status_workers and test_status_reconcile. The original clear sequence works and preserves separate holds."], "regression": ["pass", "control and tick both call eligible. The old reconciliation reader lost the pickup on a stale gate and chose the previous worker at handover. Rerunning both real checkout tests with the new reader preserved ownership and blocked duplicate admission."]}}
closed: "2026-12-15"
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

## Independent review 2026-12-15 · 51dcb03f1fd9 2026-12-15 · gpt-6.3-astra · 01a27ae9-6458-77c0-8943-ad4e4fa55fe1

- ticket-1 pass · The real fixing then none sequence in test_real_stage_clear_and_hold_in_isolated_board returned an empty refusal reason without a status write.
- ticket-2 pass · test_clear_is_ticket_specific_and_preserves_independent_holds refused a later gate and ignored another ticket’s clear.
- ticket-3 fail · The direct owner and dependency checks passed. In two worktrees at the same revision, after A and then B picked up the ticket, A ran stage none. board_at lost B’s branch and eligible admitted the ticket.
- ticket-4 pass · Ran task_index stage through Service fixtures and verified the board and admission decision using temporary repositories and a private state store. No live worker or settings changed.
- fast_check pass · test_status_workers passed including clear ordering, explicit holds, request authorization and duplicate queue checks.
- deep_check fail · The disposable CLI admitted a normal release and refused a held record, but also admitted work after an old assignee cleared a newer assignee on the same ticket.
- test fail · The original false hold is fixed. An independent active assignment can still be lost after a handover.
- regression fail · status_reconcile.held treats a stale gate pickup as inactive. In two worktrees, change the record on main, pick up the current version and publish gate from the old version. eligible returned no refusal. Both queue and dispatch call eligible.

## Review corrections 2026-12-15

The queue and board now consider applicable events in order. A previous assignee cannot clear
or advance work after a handover. The original reviewer’s stale-gate and old-clear sequences
now retain the current session and block a second worker. Both are covered in test_status_reconcile.py.

## Independent review 2026-12-15 · 6f21639628fc 2026-12-15 · gpt-6.3-astra · 01a27afd-7efd-7820-9162-336a9f2ef99a

- ticket-1 pass · In test_real_stage_clear_and_hold_in_isolated_board the CLI ran fixing then none. eligible admitted the open record without another status write. The legacy event pair also passed.
- ticket-2 pass · test_clear_is_ticket_specific_and_preserves_independent_holds refused admission after a later gate or a clear on another ticket.
- ticket-3 pass · Both stale-checkout tests retained the current assignee. test_status_workers rejected independent status and handover holds, owners, branches, dependencies, covered cases and questions. A withdrawn request still failed authorization.
- ticket-4 pass · The Service fixture used temporary Git repositories and a private state store. The actual stage CLI and board_at supplied the admission check. The live queue and settings stayed untouched.
- fast_check pass · test_status_workers passed locally at 0d9776d361, including legacy clears, ordering, real holds and duplicate suppression.
- deep_check pass · In two temporary checkouts the previous assignee’s gate and clear kept the successor active. Only the successor’s clear admitted the ticket. An independently owned record stayed blocked.
- test pass · The combined run passed all 156 tests including test_task_index, test_status_workers and test_status_reconcile. The original clear sequence works and preserves separate holds.
- regression pass · control and tick both call eligible. The old reconciliation reader lost the pickup on a stale gate and chose the previous worker at handover. Rerunning both real checkout tests with the new reader preserved ownership and blocked duplicate admission.
