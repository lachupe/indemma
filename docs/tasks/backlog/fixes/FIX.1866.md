---
id: "FIX.1866"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_quick_gate_cache.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_quick_gate_cache.py"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage E"]
landed: "28fbc1e6511b 2026-12-27"
proven: "f2af430fc5cf 2026-12-27 test_quick_gate_cache.py"
proof_landing: "28fbc1e6511b 2026-12-27"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1866 — Account for room budget and water mode in Godot result reuse

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Account for room budget and water mode in Godot result reuse. Preserve normal operation. No performance changes or bake.

## Acceptance

- Override changes cannot reuse another configuration's passes under coarse or traced keys.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_quick_gate_cache.py and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/ops.md for the trace and proof.

## Independent review 2026-12-26 · 29505615b4e4 · Codex second_e and refresh_high

- reviewer: Codex second_e and refresh_high
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: 29505615b4e4
- verdict: land
- check: test_quick_gate_cache.py
- source: Stage E review and subsequent corrections in <storage>/agy-stage-e/second-e.md following <storage>/agy-stage-e/review-e.md. See ticket-specific regression checks and the combined landing gate.
- recorded_by: 01a2af9d-7834-72a1-b37a-bdfb61c122b3

## Independent review 2026-12-27 · 28fbc1e6511b · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-27
- sha: 28fbc1e6511b
- verdict: land
- check: test_quick_gate_cache.py
- source: <storage>/topics/perf-229-1227/review-landing.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Independent review 2026-12-27 · cd7d4c47d666 · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-27
- sha: cd7d4c47d666
- verdict: land
- check: test_quick_gate_cache.py
- source: <storage>/topics/perf-229-1227/review-landing.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Note 2026-12-28

The review of 2026-12-27 is of cd7d4c47d6, the branch's last commit, which is on main since ce83e81621 and contains 28fbc1e651, the commit named as landed (the two differ in three strict=True). The reviewed text is what landed; only the comparison of the numbers says a review is missing.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
