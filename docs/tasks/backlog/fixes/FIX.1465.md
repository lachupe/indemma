---
id: "FIX.1465"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "A closed ticket reopened to needs-verification stands at the stage its missing part asks for"}
topic_plan: "self"
fast_check: "tests/test_closing_rule.py"
deep_check: "none"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing"]
stage: "in-progress"
branch: "fix/1465-1466-1127-tickets-1223"
worktree: "mume3d-bf-tasks"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-tasks", "branch": "fix/1465-1466-1127-tickets-1223", "started": "2026-12-23T16:18:33Z"}
---

# FIX.1465 — Reopening a closed ticket leaves it without a stage, so no picture run or landing list finds it
## Goal and scope

Request: Orga (coordinator), 2026-12-22, from the recording of the reopened tickets' pictures.
Outcome: closing drops the stage, and `task_index.py set ID needs-verification` on a closed ticket does not bring one back. The ticket is open again, but the picture queue and the pipeline view do not show it (FIX.1191 and 18 others on 2026-12-22).
Constraints: ADR 0521.

Fact and owner: no registry fact (process tool); the owner is set_status() in tools/task_index.py.

## Acceptance

- A closed ticket that is reopened to needs-verification stands at the stage its missing part asks for (settle()), without a second command.

## Validation

test_closing_rule.py

## Limits 2026-12-23 (Bugfixing)

A closed ticket without a landing reopens without a stage: FIX.791 lets no ticket stand at shots or live without landing evidence. A landed one with nothing missing is refused as needs-verification and is reopened as open.
