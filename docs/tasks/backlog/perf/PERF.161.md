---
id: "PERF.161"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Board and orga"
verification: {"test": "Only directed user or session messages and coordinator calls trigger dispatch"}
topic_plan: "self"
fast_check: "Run dispatch and provider tests with fake adapters"
deep_check: "Replay actual coordinator trigger references without spawning models"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga"]
stage: "handed-over"
branch: "perf/coordinator-wakes-1220"
worktree: "mume3d"
assignment: {"session": "01a292c6-c934-7aa3-b948-b9415db90fe7", "name": "Board and orga", "machine": "archalpha", "worktree": "mume3d", "branch": "perf/coordinator-wakes-1220", "started": "2026-12-20T18:58:21Z"}
---

# PERF.161 — Wake the coordinator only for direct messages and its own calls
## Goal and scope

User on 2026-12-20 requested “he should only wake up on his calls or messages towards him” and chose “Wake for user and session messages. Save automated reminders for the next run.”

## Acceptance

- User and session messages addressed to the coordinator wake it. Automated reminders stay available in the inbox without starting a run.
- Unchanged work, unrelated jobs and queue activity stay quiet, including across upgrade. Retain the coordinator's own job completions, explicit retries and scheduled bake calls.
- Preserve the dispatch lock, provider order, low effort and existing message resolution rules.

## Validation

tests/test_status_dispatch.py and tests/test_status_providers.py

## Decisions and evidence

ADR 0446 revises ADR 0444. Six of seventeen runs from 17:58 through 19:25 CET had only automated reminders.

## Handoff / resume

Implement and replay the recorded triggers.

## Note 2026-12-20

68 focused tests passed. Replayed 17 recorded trigger sets, retaining 10 direct-message runs and one coordinator job completion, deferring six reminder-only runs.
