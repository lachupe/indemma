---
id: "FIX.2169"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "The acceptance bullets hold in the named test and count"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "65f955cdc6e0 2026-12-29"
landed_work: "5aad5e526910"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "98c4b2ac484c", "verdict": "land", "check": ["knob_way_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-153.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "65f955cdc6e0 2026-12-29"}
closed: "2026-12-29"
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
