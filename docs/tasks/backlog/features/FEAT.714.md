---
id: "FEAT.714"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Performance"
verification: {"test": "test_status_providers covers model and effort"}
topic_plan: "self"
fast_check: "tests/test_status_providers.py"
deep_check: "The start of the PERF.167 worker"
implementers: ["Performance", "b14c3282-4367-48a0-b439-d38e65fc583f"]
stage: "in-progress"
branch: "perf/pipeline-audit-1221"
worktree: "mume3d-perfaudit"
assignment: {"session": "b14c3282-4367-48a0-b439-d38e65fc583f", "name": "Performance", "machine": "archalpha", "worktree": "mume3d-perfaudit", "branch": "perf/pipeline-audit-1221", "started": "2026-12-21T22:40:22Z"}
---

# FEAT.714 — The typed worker launcher takes a model and an effort

## Goal and scope

Request: the user, 2026-12-21: "start a subsession implementing it - in normal worker mode. Opus medium (5.6 now, fix files for workers if needed) and sonnet workers (also 5.6)".
Outcome: `tools/status_providers.py start` takes `--model` and `--effort` for one start. Without them a worker starts as before (Sonnet for the standard tier). The names `opus` and `sonnet` already answer as claude-opus-5-6 and claude-sonnet-5-6 (checked 2026-12-21), so no file names a version.
Fact and owner: none.

## Acceptance

- `start claude fixer ID --model=opus --effort=medium` starts that model at that effort; without the options the command is the one of before.
- An effort for a provider that does not take one is refused with a sentence.

## Validation

- Fast: `tests/test_status_providers.py`.
- Deep: the start of PERF.167's worker.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing
Validation: none
Next action: gate and hand over
Blockers / unverified: none
