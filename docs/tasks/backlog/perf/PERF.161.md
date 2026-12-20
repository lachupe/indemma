---
id: "PERF.161"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"test": "Only directed user or session messages and coordinator calls trigger dispatch"}
topic_plan: "self"
fast_check: "Run dispatch and provider tests with fake adapters"
deep_check: "Replay actual coordinator trigger references without spawning models"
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
