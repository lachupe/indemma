---
id: "PERF.161"
kind: "perf"
status: "needs-verification"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"test": "Only directed user or session messages and coordinator calls trigger dispatch"}
topic_plan: "self"
fast_check: "Run dispatch and provider tests with fake adapters"
deep_check: "Replay actual coordinator trigger references without spawning models"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga"]
landed: "d87c46428fcc 2026-12-20"
proven: "d87c46428fcc 2026-12-20 test_status_dispatch.py,test_status_providers.py"
proof_landing: "d87c46428fcc 2026-12-20"
stage: "live"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare PERF.161"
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
