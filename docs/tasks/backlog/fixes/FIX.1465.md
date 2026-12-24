---
id: "FIX.1465"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A closed ticket reopened to needs-verification stands at the stage its missing part asks for"}
topic_plan: "self"
fast_check: "tests/test_closing_rule.py"
deep_check: "none"
landed: "7b5b5bfcce8b 2026-12-24"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "DeepSeek worker bf-ds-tasks", "mume-9f"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "0786aa6219ee", "verdict": "land", "check": ["test_closing_rule.py"], "source": "<storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session", "landed": "7b5b5bfcce8b 2026-12-24", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
closed: "2026-12-24"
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

## Independent review 2026-12-23 · b5f5583b415c · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: b5f5583b415c
- verdict: land
- check: test_closing_rule.py
- source: <storage>/topics/bugfixing-1223/review-tasks.md; review started by the Bugfixing session, which led the DeepSeek builder and wrote the last two commits
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · 0786aa6219ee · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: 0786aa6219ee
- verdict: land
- check: test_closing_rule.py
- source: <storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
