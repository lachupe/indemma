---
id: "FIX.1466"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "With one refused ticket the printed lines match what the ledger holds"}
topic_plan: "self"
fast_check: "tests/test_task_index.py"
deep_check: "none"
---

# FIX.1466 — A command on several tickets reports each as done, then writes none of them when one is refused
## Goal and scope

Request: Orga (coordinator), 2026-12-22, from the recording of the reopened tickets' pictures.
Outcome: `task_index.py stage`, `pickup`, `handover`, `release` and `close` on several tickets print each one as done. When one is refused they exit inside records.write(), which puts all of them back. On 2026-12-22 sixteen tickets read `stage shots` and none was written, because FIX.1203 was refused.
Constraints: ADR 0521.

Fact and owner: no registry fact (process tool); the owner is run() in tools/task_index.py with write() in tools/records.py.

## Acceptance

- With one refused ticket the others are written, or nothing is printed as done. The printed lines match the ledger.

## Validation

test_task_index.py
