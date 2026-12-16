---
id: "FIX.1177"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_status_board.py"}
topic_plan: "self"
fast_check: "tests/test_status_board.py"
deep_check: "tests/test_status_providers.py and live package preview"
implementers: ["01a27bd1-c990-7730-b2b5-88691f389d0b"]
stage: "gate"
branch: "feat/topic-readiness"
assignment: {"session": "01a27bd1-c990-7730-b2b5-88691f389d0b", "machine": "archalpha", "started": "2026-12-16T00:39:58Z"}
---

# FIX.1177 — Count each landing package once and show the actual gate phase
## Goal and scope

Request: User, 2026-12-16, “Nothing is landing, slots are free, but some baking is running on arch”
Outcome: Report the actual landing package once, distinguish landing from bake jobs and show the latest confirmed step.
Depends on: none
Constraints: ADR 0368, read-only on the host. A landing can run without a world bake.

Fact and owner: status.machine_snapshot, tools/status_store.py:put_machine

## Acceptance

- Pair a named coordinator launcher and its matching package even without the launch prefix. Keep unrelated jobs separate.
- Treat land_package as landing. Keep direct bake commands distinct. Show a confirmed gate phase without exposing raw logs.

## Validation

tests/test_status_board.py and tests/test_status_providers.py cover the actual coord and package forms and phase display.

## Decisions and evidence

topic639a reported no bake needed in land.log but displayed twice as bake. Separate cave-shell tests used a temporary directory and no Godot slot.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: feat/topic-readiness
Implemented: Accurate package identity and phase
Validation: See branch gate
Next action: Independent review and live readback
Blockers / unverified: None
