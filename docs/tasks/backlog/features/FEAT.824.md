---
id: "FEAT.824"
kind: "feature"
status: "done"
priority: "P1"
track: "Hardening"
area: "feature"
renamed_from: []
owner: "unassigned"
requests: ["2574cae3ea92755fb0fbfafd61635dee"]
verification: {"scenario": "As the acceptance says, by smoke"}
topic_plan: "self"
fast_check: "group card smokes"
deep_check: "landing gate"
implementers: ["Group card, moves, assist", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "934dd6b8bda2 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "7c6642a6b54f", "verdict": "land", "check": ["smart_panel_smoke", "follow_protect_smoke", "badges_smoke"], "source": "<storage>/reviews-1227/review-group-card.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "934dd6b8bda2 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.824 — Offer Assist as soon as a group member fights, also while riding
## Goal and scope

Request (the user, in game, 2026-12-27): "we need a button, or quick action to assist. IF group member engages - offer"
Outcome: Assist is offered the moment a group member in the room fights.

## Acceptance

- A group member in the room starts to fight and the player does not: Assist NAME is offered, standing or riding.
- Never offered against a player (the row's `aggressive` rule stays).

## Validation

The smart panel smoke, with the player riding and standing.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/2574cae3ea92755fb0fbfafd61635dee.webp`. The row `assist` of data/ui/smart_panel.json exists but asks for `position: standing`; the user was riding or following a rider when nothing was offered.

Session log, 2026-12-27 (Live session bugs): In the log: the fights the user joined by typing it, 13:13:03 (line 4902, a brown fox) and 13:13:38 (line 5240, a crippled deer). Log: `<storage>/perf/live-1227-position/all-2026-12-27-125105.log` (both machines).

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
- check: smart_panel_smoke, follow_protect_smoke, badges_smoke
- source: <storage>/reviews-1227/review-group-card.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
