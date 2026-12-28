---
id: "FIX.2073"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["f779a31ee8d564a36985ffc51c6be352"]
verification: {"scenario": "A card with a health bar has no health word"}
topic_plan: "self"
fast_check: "group card smoke"
deep_check: "landing gate"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Group card", "Group cards", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "e9e25bfe2b56 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "7c6642a6b54f", "verdict": "land", "check": ["group_frames_smoke"], "source": "<storage>/reviews-1227/review-group-card.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "e9e25bfe2b56 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2073 — The word healthy goes from a group member's card
## Goal and scope

Request (the user, in game, 2026-12-27): "word "healthy" is not quite necessary when the hp bars ar ethere (groupie avatar info bar)"
Outcome: the card shows health by its bar alone.

## Acceptance

- With a health bar on the card no health word stands on it; the word stays in the tooltip.
- A state the bar cannot show (sleeping, resting, fighting) stays.

## Validation

The group card smoke.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/f779a31ee8d564a36985ffc51c6be352.webp`. Drawn by src/runtime/hud/group_frames.gd / unit_frame.gd.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none

## Independent review 2026-12-27 · 7c6642a6b54f · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 7c6642a6b54f
- verdict: land
- check: group_frames_smoke
- source: <storage>/reviews-1227/review-group-card.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
