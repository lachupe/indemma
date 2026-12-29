---
id: "FIX.2169"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "The acceptance bullets hold in the named test and count"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "98c4b2ac484c", "verdict": "land", "check": ["knob_way_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-153.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1229m@5aad5e52691047bf783fec95475e384e4fa1f458"
worktree: "mume3d-bf-1352"
stage_note: "no bake, reviewed LAND, gate PASSED 17/17 + 12 Python"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1352", "branch": "fix/bugfixing-nobake-1229m@5aad5e52691047bf783fec95475e384e4fa1f458", "started": "2026-12-29T11:48:44Z"}
---

# FIX.2169 — Four doors in rock mouths may still stand empty when found: 107235 west, 107238 east, 11595 north, 7349 south
## Goal and scope

Request: left over from FIX.2152 (hidden boulder door), found by its review and its worker on 28 Dec 2026, from code and data; nobody has looked at the four places.
Outcome: these ways follow the rule of FIX.2152: unfound nothing shows, found and shut the leaf fills the mouth, open the mouth is free.
Constraints: 107235 west and 107238 east take their leaf from a house model; 11595 north (covered) and 7349 south are drawn by CaveMouth.build_abutment_opening(), which sets no frame opening. The fallback heap for a rock model that is not installed keeps the old behaviour too.

## Acceptance

- The four ways are checked in the three states and those with the fault are cured, or the ticket says why they have none.

## Validation

Checks: tests/knob_way_smoke.gd extended to these ways.

## Decisions and evidence

Review: storage/bugfixing-ten-1227/review-2152.md, finding 6 and answer 5.

## Handoff / resume

Updated: 2026-12-28 (CET)
Implemented: nothing
Next action: after FIX.2152 has landed, measure the four ways with knob_way_smoke

## Independent review 2026-12-29 · 98c4b2ac484c · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 98c4b2ac484c
- verdict: land
- check: knob_way_smoke
- source: storage/topics/bugfixing-1224b/review-independent-153.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

2026-12-29: 11595 north is right in pictures; 107235 west and 107238 east open and shut, but the open brushwood hangs in the air; 7349 south still shows bare rock. The rest is FIX.2312.
