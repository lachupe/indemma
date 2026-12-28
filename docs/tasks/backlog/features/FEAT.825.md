---
id: "FEAT.825"
kind: "feature"
status: "done"
priority: "P1"
track: "Hardening"
area: "feature"
renamed_from: []
owner: "unassigned"
requests: ["2cd72c1a9c84a39a32df521836ecfcd8"]
verification: {"scenario": "A butcher is shown at work from start to finish or interruption"}
topic_plan: "self"
fast_check: "butcher smoke"
deep_check: "quick gate landing"
implementers: ["Campfire and butchering shown", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "25e3e9a650b6 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "760e16cc9c", "verdict": "land", "check": ["skill_acts_smoke"], "remaining": "own live butchering not observed in play; 3 pre-existing orc fight-back failures in skill_acts_smoke match origin/main; no visual capture", "source": "<storage>/reviews-1227/review-butcher-clock.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "25e3e9a650b6 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.825 — Butchering is shown: the one who butchers works on the corpse
## Goal and scope

Request (the user, in game, 2026-12-27): "no butchering animation"
Outcome: a figure that butchers is seen working on the corpse, from `starts butchering` to `finishes butchering`.

## Acceptance

- `Kwarin starts butchering the corpse of a brown fox.` shows Kwarin bent over that corpse until `finishes butchering` or an interruption; the player's own butchering likewise.

## Validation

A smoke on the lines start, finish and interruption.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/2cd72c1a9c84a39a32df521836ecfcd8.webp`. In the picture the butcher was riding a mule.

Session log, 2026-12-27 (Live session bugs): In the log: starts butchering 13:13:21 (line 5140) and 13:14:15 (line 5974), finishes 13:13:26 (line 5164) and 13:14:20 (line 5993). Log: `<storage>/perf/live-1227-position/all-2026-12-27-125105.log` (both machines).

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none

## Independent review 2026-12-27 · 760e16cc9c · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 760e16cc9c
- verdict: land
- check: skill_acts_smoke
- remaining: own live butchering not observed in play; 3 pre-existing orc fight-back failures in skill_acts_smoke match origin/main; no visual capture
- source: <storage>/reviews-1227/review-butcher-clock.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
