---
id: "FIX.1807"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "body_action_lifetime_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "body_action_lifetime_smoke"
deep_check: "figure_pool_smoke"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage C"]
landed: "6040b17f5a3b 2026-12-27"
landed_work: "6040b17f5a3b"
review: {"reviewer": "Codex second_runtime_c", "model": "gpt-6.3-astra high", "day": "2026-12-26", "sha": "0c0c8ebdcd22", "verdict": "land", "check": ["body_action_lifetime_smoke"], "source": "storage/agy-stage-c/second-runtime.md after review-runtime.md. Reviewed in the combined Stage C branch.", "topic": {}, "recorded_by": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "landed": "6040b17f5a3b 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1807 — Tie action timers to the lifetime of their figure

## Goal and scope

User, 2026-12-26

> Go ahead with Stage C. Verify the findings, open tickets for the confirmed ones, fix them and add regression tests. Use workers and pick the models yourself. Leave performance to the performance session.

Tie action timers to the lifetime of their figure. Preserve normal operation. No performance changes or bake.

## Acceptance

- Detached figures must not request a null tree and retired figures must not be accessed on timeout. Keep live completion and cancellation tokens.
- Exercise the failure and the successful path without a live game.

## Validation

tests/body_action_lifetime_smoke.gd and figure_pool_smoke.

## Decisions and evidence

AGY concurrency review checked against f1f09e6ed2. See storage/agy-stage-c/body.md for the ownership trace and proof.

## Independent review 2026-12-26 · 0c0c8ebdcd22 · Codex second_runtime_c

- reviewer: Codex second_runtime_c
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: 0c0c8ebdcd22
- verdict: land
- check: body_action_lifetime_smoke
- source: storage/agy-stage-c/second-runtime.md after review-runtime.md. Reviewed in the combined Stage C branch.
- recorded_by: 01a2af9d-7834-72a1-b37a-bdfb61c122b3

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
