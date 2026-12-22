---
id: "FIX.1487"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "the smoke fails when a hidden layer comes back within the shot's frames (tests/capture_console_smoke.gd)"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "tests/capture_console_smoke.gd"
deep_check: "none: a test's own robustness, no picture involved"
---

# FIX.1487 — The capture console smoke checks #hide right after it is applied, not in the frames a shot draws
## Goal and scope

Request: FIX.1478 review r2 (2026-12-22, finding R2-6, <storage>/topics/shaders-1221/1478-review-r2.md): tests/capture_console_smoke.gd checks the hidden layers right after `apply()`, with no frames in between, while a real shot draws three frames first.
Outcome: the smoke checks what `#hide` leaves out in the frames a shot draws (through the console's own shot path or the same three frames), and that everything is back after the shot.
Depends on: FIX.1478 (the layers and `@hide`).
Constraints: tools only; the capture console stays the one source of truth for what a set-up line means.

Fact and owner: none (a tool's behaviour).

## Acceptance

- The smoke fails if a hidden layer comes back within the frames a shot draws.
- It still passes on the small made-up world the package moved it to.

## Validation

Fast: tests/capture_console_smoke.gd. Deep: none needed (a tool check).

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from FIX.1478's review r2.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: none
Validation: none
Next action: pick up after FIX.1478 lands.
Blockers / unverified: none
