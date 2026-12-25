---
id: "FEAT.714"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_status_providers covers model and effort"}
topic_plan: "self"
fast_check: "tests/test_status_providers.py"
deep_check: "The start of the PERF.167 worker"
implementers: ["Performance", "b14c3282-4367-48a0-b439-d38e65fc583f"]
landed: "af0b7d0aa386 2026-12-22"
landed_work: "af0b7d0aa386"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
