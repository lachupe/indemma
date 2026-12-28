---
id: "FIX.1819"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "weapons_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "weapons_smoke"
deep_check: "Exercise KitLoad replacements and pooled figures"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage E"]
landed: "0a4089c52ec3 2026-12-27"
landed_work: "93b9ca529a5b"
review: {"reviewer": "Codex second_e and refresh_high", "model": "gpt-6.3-astra high", "day": "2026-12-26", "sha": "29505615b4e4", "verdict": "land", "check": ["weapons_smoke"], "source": "Stage E review and subsequent corrections in <storage>/agy-stage-e/second-e.md following <storage>/agy-stage-e/review-e.md. See ticket-specific regression checks and the combined landing gate.", "topic": {}, "recorded_by": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "landed": "0a4089c52ec3 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1819 — Apply the current body effects to late weapon models

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Apply the current body effects to late weapon models. Preserve normal operation. No performance changes or bake.

## Acceptance

- A weapon loaded after its stand-in receives current body effects and shadow exclusions and resets when solid. Handle discarded mounts.
- Exercise the failure and the successful path without a live game.

## Validation

tests/weapons_smoke.gd and Exercise KitLoad replacements and pooled figures.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/runtime.md for the trace and proof.

## Independent review 2026-12-26 · 29505615b4e4 · Codex second_e and refresh_high

- reviewer: Codex second_e and refresh_high
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: 29505615b4e4
- verdict: land
- check: weapons_smoke
- source: Stage E review and subsequent corrections in <storage>/agy-stage-e/second-e.md following <storage>/agy-stage-e/review-e.md. See ticket-specific regression checks and the combined landing gate.
- recorded_by: 01a2af9d-7834-72a1-b37a-bdfb61c122b3

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
