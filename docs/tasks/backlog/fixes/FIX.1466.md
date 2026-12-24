---
id: "FIX.1466"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "With one refused ticket the printed lines match what the ledger holds"}
topic_plan: "self"
fast_check: "tests/test_task_index.py"
deep_check: "none"
landed: "7b5b5bfcce8b 2026-12-24"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "DeepSeek worker bf-ds-tasks", "mume-9f"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "0786aa6219ee", "verdict": "land", "check": ["test_task_index.py"], "source": "<storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session", "landed": "7b5b5bfcce8b 2026-12-24", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
closed: "2026-12-24"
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

## Independent review 2026-12-23 · b5f5583b415c · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: b5f5583b415c
- verdict: land
- check: test_task_index.py
- source: <storage>/topics/bugfixing-1223/review-tasks.md; review started by the Bugfixing session, which led the DeepSeek builder and wrote the last two commits
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · 0786aa6219ee · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: 0786aa6219ee
- verdict: land
- check: test_task_index.py
- source: <storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
