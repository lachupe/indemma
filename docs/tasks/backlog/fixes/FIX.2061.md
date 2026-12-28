---
id: "FIX.2061"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["dedc1693bf6537fa20b70a48ffd4a996"]
verification: {"scenario": "A group tell has its own colour, own and others'"}
topic_plan: "self"
fast_check: "group and comms smokes"
deep_check: "landing gate"
implementers: ["Group and comms colours", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "94ac2c443fa0 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "b8e0dd219b3d", "verdict": "land", "check": ["important_log_smoke", "log_hookup_smoke"], "source": "<storage>/reviews-1227/review-group-comms.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "94ac2c443fa0 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2061 — Communications keeps the lines' colours; your own group tell in the Log has the tell colour
## Goal and scope

Request (the user, in game, 2026-12-27): "communication tab should store the colours, You tell the group in log should be tell colour too"
Outcome: Communications shows its lines in the colours they had, and the player's own group tell in the Log has the colour of a group tell, as another's has.

## Acceptance

- A line in Communications keeps the colours it came with, also after the window is closed and opened and after a restart where the lines are kept.
- `You tell the group '...'` in the Log has the same colour as `Kwarin tells the group '...'`.

## Validation

A smoke for each of the two results.

## Decisions and evidence

No picture was sent with it. Pictures of the requests beside it show `You tell the group` in plain white and `Kwarin tells the group` in green, while `You tell Kwarin` is green.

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
- check: important_log_smoke, log_hookup_smoke
- source: <storage>/reviews-1227/review-group-comms.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
