---
id: "FIX.2078"
kind: "fix"
status: "needs-verification"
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
stage: "shots"
stage_note: "landed 2026-12-27; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply \u00b7 Missing to close: the picture check (the request stores a camera) \u00b7 planned: scenario \u00b7 A pointer over the Transcript picks nothing in the world"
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
