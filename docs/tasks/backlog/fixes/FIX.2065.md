---
id: "FIX.2065"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["34a75533102055ef769c2b9ebaa7c296"]
verification: {"scenario": "As the acceptance says, by smoke"}
topic_plan: "self"
fast_check: "group card smokes"
deep_check: "landing gate"
implementers: ["Group card, moves, assist", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "1480a30db220 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "7c6642a6b54f", "verdict": "land", "check": ["follow_protect_smoke", "group_frames_smoke"], "source": "<storage>/reviews-1227/review-group-card.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "1480a30db220 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2065 — The words leads and following are written over the name on a group member's card
## Goal and scope

Request (the user, in game, 2026-12-27): "group icon of kwadir is broke with leads - following written over it"
Outcome: the card shows the name whole and the relation words beside or under it, never over it.

## Acceptance

- Name, `leads`, `following` and the health word never overlap on a card, at every card size and for long names.

## Validation

A smoke that lays out a card with a long name and both words and checks the rectangles.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/34a75533102055ef769c2b9ebaa7c296.webp`. Drawn by src/runtime/hud/group_frames.gd (LEADS_TEXT). The card read `Kwadi` with `leads · following` over its end.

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
- check: follow_protect_smoke, group_frames_smoke
- source: <storage>/reviews-1227/review-group-card.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
