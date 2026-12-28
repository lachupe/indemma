---
id: "FIX.1801"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_godot_slot.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_godot_slot.py"
deep_check: "dummy process interruption fixtures"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage C"]
landed: "37020a7da2c9 2026-12-27"
landed_work: "6040b17f5a3b"
review: {"reviewer": "Codex second_slots_c", "model": "gpt-6.3-astra high", "day": "2026-12-26", "sha": "625ed82978d4", "verdict": "land", "check": ["test_godot_slot.py"], "source": "storage/agy-stage-c/second-slots.md after review-slots.md. Reviewed in the combined Stage C branch.", "topic": {}, "recorded_by": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "landed": "37020a7da2c9 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1801 — Reap interrupted Godot commands and settle package slot records

## Goal and scope

User, 2026-12-26

> Go ahead with Stage C. Verify the findings, open tickets for the confirmed ones, fix them and add regression tests. Use workers and pick the models yourself. Leave performance to the performance session.

Reap interrupted Godot commands and settle package slot records. Preserve normal operation. No performance changes or bake.

## Acceptance

- Terminate and reap owned children on wrapper interruption and finish tracking in both package and regular paths.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_godot_slot.py and dummy process interruption fixtures.

## Decisions and evidence

AGY concurrency review checked against f1f09e6ed2. See storage/agy-stage-c/slot.md for the ownership trace and proof.

## Independent review 2026-12-26 · 083626837992 · Codex second_slots_c

- reviewer: Codex second_slots_c
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: 083626837992
- verdict: land
- check: test_godot_slot.py
- source: storage/agy-stage-c/second-slots.md after review-slots.md. Reviewed in the combined Stage C branch.
- recorded_by: 01a2af9d-7834-72a1-b37a-bdfb61c122b3

## Independent review 2026-12-26 · 625ed82978d4 · Codex second_slots_c

- reviewer: Codex second_slots_c
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: 625ed82978d4
- verdict: land
- check: test_godot_slot.py
- source: storage/agy-stage-c/second-slots.md after review-slots.md. Reviewed in the combined Stage C branch.
- recorded_by: 01a2af9d-7834-72a1-b37a-bdfb61c122b3

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
