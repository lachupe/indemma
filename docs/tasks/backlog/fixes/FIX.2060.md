---
id: "FIX.2060"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["863c7b25194d179738760dade5428d5b"]
verification: {"scenario": "The group card shows no gtell word"}
topic_plan: "self"
fast_check: "group and comms smokes"
deep_check: "landing gate"
implementers: ["Group and comms colours", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "3186be9ba90d 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "b8e0dd219b3d", "verdict": "land", "check": ["group_asks_smoke"], "source": "<storage>/reviews-1227/review-group-comms.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "3186be9ba90d 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2060 — Remove the gtell words from under a group member's card
## Goal and scope

Request (the user, in game, 2026-12-27): "remove gtell from under group member avatar"
Outcome: the `gtell` words under the group cards go; the group tell stays on its key and command.

## Acceptance

- Nothing stands under the group cards with a group.
- The group tell key and `#prompt gtell:` still work.

## Validation

The group smokes; no `gtell` button node is made.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/863c7b25194d179738760dade5428d5b.webp`. Made by `src/runtime/hud/group_asks.gd` (`gtell`).

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none

## Independent review 2026-12-27 · b8e0dd219b3d · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: b8e0dd219b3d
- verdict: land
- check: group_asks_smoke
- source: <storage>/reviews-1227/review-group-comms.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
