---
id: "FIX.2062"
kind: "fix"
status: "open"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "Who and where list"
requests: ["e67e261bf51e3a8b5195d7fb1a4bf939"]
verification: {"test": "Close dialog closes the who and where window"}
topic_plan: "self"
fast_check: "info_window_smoke"
deep_check: "landing gate"
implementers: ["Who and where list", "a8358f32-4336-57b9-99e6-a54794557bfe"]
stage: "in-progress"
branch: "feat/who-where-tell-1227"
worktree: "mume3d-who-where"
assignment: {"session": "a8358f32-4336-57b9-99e6-a54794557bfe", "name": "Who and where list", "machine": "archalpha", "worktree": "mume3d-who-where", "branch": "feat/who-where-tell-1227", "started": "2026-12-27T12:15:16Z"}
---

# FIX.2062 — The who and where window does not close on Escape
## Goal and scope

Request (the user, in game, 2026-12-27): "who and where window wont close on escape"
Outcome: Escape closes the Who / Where / Track window as it closes every other window.

## Acceptance

- With the window open, Close dialog (Escape) closes it, and it is the top-most dialog when opened last.

## Validation

`tests/info_window_smoke.gd`.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/e67e261bf51e3a8b5195d7fb1a4bf939.webp`. Cause: `SkillIntelWindow` never joins `DialogStack`. Fixed on FEAT.801's branch `feat/who-where-tell-1227`.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none
