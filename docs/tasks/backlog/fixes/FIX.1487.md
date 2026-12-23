---
id: "FIX.1487"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "FIX.1487, 1135, 1136: capture smoke, release export"
verification: {"test": "the smoke fails when a hidden layer comes back within the shot's frames (tests/capture_console_smoke.gd)"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "tests/capture_console_smoke.gd"
deep_check: "none: a test's own robustness, no picture involved"
implementers: ["3d54c1ec-5f31-4473-9c35-af5d5eddfd7d", "FIX.1486 and FIX.1487 capture refusals", "FIX.1487, 1135, 1136: capture smoke, release export"]
review: {"reviewer": "fresh Opus reviewer", "model": "opus", "day": "2026-12-23", "sha": "2b3fcb58131c", "verdict": "land", "check": ["capture_console_smoke"], "source": "<storage>/topics/stabilize-1223/1487-review.md", "topic": {}, "recorded_by": "3d54c1ec-5f31-4473-9c35-af5d5eddfd7d"}
stage: "baking"
branch: "fix/1486-capture-refusal-1223"
worktree: "trusting-kalam-d3638b"
stage_note: "package nb032b"
assignment: {"session": "3d54c1ec-5f31-4473-9c35-af5d5eddfd7d", "name": "FIX.1487, 1135, 1136: capture smoke, release export", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "trusting-kalam-d3638b", "branch": "fix/1486-capture-refusal-1223", "started": "2026-12-23T16:19:24Z"}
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

## Note 2026-12-23

Cause: a headless #shot returns before it draws, so the smoke could only look right after apply(). The shot's frames are now one function (take_picture) that a headless run steps through too; the smoke looks after each frame. Red with a console that restores layers on frame two.

## Independent review 2026-12-23 · 2b3fcb58131c · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-23
- sha: 2b3fcb58131c
- verdict: land
- check: capture_console_smoke
- source: <storage>/topics/stabilize-1223/1487-review.md
- recorded_by: 3d54c1ec-5f31-4473-9c35-af5d5eddfd7d
