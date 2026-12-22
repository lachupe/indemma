---
id: "PERF.161"
kind: "perf"
status: "done"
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
review: {"reviewer": "01a294da-7aef-7420-bd64-d4247dd7171c", "model": "GPT-6", "day": "2026-12-20", "scope": "154432a05aa29af26d47acf9fb8be5c4377f81f9dc17ff4f01dd891b80dcbf2e", "topic": {}, "checks": {"ticket-1": ["pass", "status_dispatch.signals filters tool actors only at wake selection. test_old_timer_unrelated_jobs_queues_and_reminders_stay_quiet retains the pending reminder and wakes once for a user message. The registered coordinator test covers session replies."], "ticket-2": ["pass", "tests/test_status_dispatch.py exercised four quiet hours after the initial call, old queue and package state, one observed own-job ending, short landing outcomes, retry after failure and both local cutoffs across DST."], "ticket-3": ["pass", "status_dispatch.tick still takes the nonblocking exclusive lock and calls status_providers.choose. The real adapter lock test and provider tests passed, including low effort. Blocked requests stay quiet and an acknowledged action remains pending."], "fast_check": ["pass", "Independently ran python3 -m unittest tests.test_status_{dispatch,providers,followup,reconcile} at d87c46428f with fake adapters. All passed."], "deep_check": ["pass", "Independent replay of board entries addressed to coordinator on Dec 20 from 16:58 to 18:26 UTC through signals and wake yielded 9 session changes and 9 quiet tool entries, without model calls. This counts individual role messages separately from the ticket replay of 17 grouped runs."], "test": ["pass", "Dispatch tests now require one call across 480 unchanged polls and another on a new message. Followup and reconcile tests confirm generated requests are saved without dispatch."], "regression": ["pass", "Checked status_service polling, status_followup and status_reconcile producers and status_dispatch state transitions. Missing or stale machine observations preserve coordinator-job signals until a fresh empty job list produces one wake. Legacy job and package keys drop quietly on upgrade, avoiding a spurious completion."]}}
closed: "2026-12-20"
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

## Independent review 2026-12-20 · d87c46428fcc 2026-12-20 · GPT-6 · 01a294da-7aef-7420-bd64-d4247dd7171c

- ticket-1 pass · status_dispatch.signals filters tool actors only at wake selection. test_old_timer_unrelated_jobs_queues_and_reminders_stay_quiet retains the pending reminder and wakes once for a user message. The registered coordinator test covers session replies.
- ticket-2 pass · tests/test_status_dispatch.py exercised four quiet hours after the initial call, old queue and package state, one observed own-job ending, short landing outcomes, retry after failure and both local cutoffs across DST.
- ticket-3 pass · status_dispatch.tick still takes the nonblocking exclusive lock and calls status_providers.choose. The real adapter lock test and provider tests passed, including low effort. Blocked requests stay quiet and an acknowledged action remains pending.
- fast_check pass · Independently ran python3 -m unittest tests.test_status_{dispatch,providers,followup,reconcile} at d87c46428f with fake adapters. All passed.
- deep_check pass · Independent replay of board entries addressed to coordinator on Dec 20 from 16:58 to 18:26 UTC through signals and wake yielded 9 session changes and 9 quiet tool entries, without model calls. This counts individual role messages separately from the ticket replay of 17 grouped runs.
- test pass · Dispatch tests now require one call across 480 unchanged polls and another on a new message. Followup and reconcile tests confirm generated requests are saved without dispatch.
- regression pass · Checked status_service polling, status_followup and status_reconcile producers and status_dispatch state transitions. Missing or stale machine observations preserve coordinator-job signals until a fresh empty job list produces one wake. Legacy job and package keys drop quietly on upgrade, avoiding a spurious completion.
