---
id: "FIX.1465"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A closed ticket reopened to needs-verification stands at the stage its missing part asks for"}
topic_plan: "self"
fast_check: "tests/test_closing_rule.py"
deep_check: "none"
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
