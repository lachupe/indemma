---
id: "FIX.2062"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["e67e261bf51e3a8b5195d7fb1a4bf939"]
verification: {"test": "Close dialog closes the who and where window"}
topic_plan: "self"
fast_check: "info_window_smoke"
deep_check: "landing gate"
implementers: ["Who and where list", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "bcf59d911493 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "b58683bd5f", "verdict": "land", "check": ["info_window_smoke", "lazy_hud_windows_smoke"], "source": "<storage>/reviews-1227/review-who-where-tell.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "bcf59d911493 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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

## Independent review 2026-12-27 · b58683bd5f · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: b58683bd5f
- verdict: land
- check: info_window_smoke, lazy_hud_windows_smoke
- source: <storage>/reviews-1227/review-who-where-tell.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
