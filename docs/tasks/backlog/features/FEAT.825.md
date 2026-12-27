---
id: "FEAT.825"
kind: "feature"
status: "needs-verification"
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
stage: "shots"
stage_note: "landed 2026-12-27; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply \u00b7 Missing to close: the rest of the work: own live butchering not observed in play; 3 pre-existing orc fight-back failures in skill_acts_smoke match origin/main; no visual capture; a review of what landed (it judged 760e16cc9c, the work is 25e3e9a650b6); the picture check (the request stores a camera) \u00b7 planned: scenario \u00b7 A butcher is shown at work from start to finish or interruption"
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
