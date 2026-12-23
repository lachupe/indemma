---
id: "FIX.1466"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-9f"
verification: {"scenario": "With one refused ticket the printed lines match what the ledger holds"}
topic_plan: "self"
fast_check: "tests/test_task_index.py"
deep_check: "none"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "b5f5583b415c", "verdict": "land", "check": ["test_task_index.py"], "source": "<storage>/topics/bugfixing-1223/review-tasks.md; review started by the Bugfixing session, which led the DeepSeek builder and wrote the last two commits", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "DeepSeek worker bf-ds-tasks", "mume-9f"]
stage: "handed-over"
branch: "fix/bugfixing-batch-1223@f67f6b50748118240a0ccfbe47d10bab1fc2d60c"
worktree: "mume3d-bf-tasks"
stage_note: "In the batch fix/bugfixing-batch-1223; reviewed LAND; gate passed 2026-12-23 (15 smokes, 26 Python modules)."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-tasks", "branch": "fix/bugfixing-batch-1223@f67f6b50748118240a0ccfbe47d10bab1fc2d60c", "started": "2026-12-23T19:39:09Z"}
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
