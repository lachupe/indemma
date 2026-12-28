---
id: "FIX.2078"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["888b47ca606bf08941eb44eba90f82b0"]
verification: {"scenario": "A pointer over the Transcript picks nothing in the world"}
topic_plan: "self"
fast_check: "hover smoke"
deep_check: "landing gate"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Hover behind windows", "Transcript", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "c5bcdd0b73d5 2026-12-27"
landed_work: "c5bcdd0b73d5"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "c5bcdd0b73d5", "verdict": "land", "check": ["hover_behind_windows_smoke", "wheel_panels_smoke"], "source": "<storage>/reviews-1227/review-hover-behind.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "c5bcdd0b73d5 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2078 — The mouse over the Transcript shows tooltips of things behind it
## Goal and scope

Request (the user, in game, 2026-12-27): "in transcript mouse still shows tooltips for invisible objects behind"
Outcome: what a window covers is not hovered.

## Acceptance

- With the pointer over the Transcript, full screen or not, no name, card or highlight of the world behind it appears.

## Validation

A smoke: a pointer over the Transcript picks nothing in the world.

## Decisions and evidence

No picture was sent.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none

## Independent review 2026-12-27 · c5bcdd0b73d5 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: c5bcdd0b73d5
- verdict: land
- check: hover_behind_windows_smoke, wheel_panels_smoke
- source: <storage>/reviews-1227/review-hover-behind.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
