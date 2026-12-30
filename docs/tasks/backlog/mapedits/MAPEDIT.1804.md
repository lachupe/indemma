---
id: "MAPEDIT.1804"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Tharbad reshaping"
verification: {"visual": "Align the yard, guild and shop above the northern street row, keep compact mansion east of yard with west wall bare. Fit internal plots on south bank per \u201cWhy not use the inner space instead?\u201d Keep four pursuit circuits and the south gate."}
topic_plan: "self"
fast_check: "Solve layout and check every changed edge, both ways, plus plot fit and spec drift."
deep_check: "Package bake and inspect full approaches, collision and group placement at the revised streets and river."
stage: "handed-over"
branch: "mapedit/tharbad-city-30"
worktree: "mume3d-tharbad-city-30"
stage_note: "Combined Tharbad branch. House Kit completed changes. Coordinator request follows gate on final tip. Shared bake and first looks per storage/topics/tharbad-30/postbake.md remain."
assignment: {"session": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "name": "Tharbad reshaping", "machine": "archalpha", "worktree": "mume3d-tharbad-city-30", "branch": "mapedit/tharbad-city-30", "started": "2026-12-30T09:10:28Z"}
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "6f05406a", "Tharbad reshaping"]
review: {"reviewer": "city_review", "model": "Codex", "day": "2026-12-30", "sha": "c633952e16a9", "verdict": "land", "check": ["test_tharbad_details.py", "test_tharbad_small.py", "test_tharbad_small_baked.py"], "measured": "Three straight 16 m connections, 10 dry infill sites and 26 houses at distance.", "remaining": "Shared package bake, first looks and traversal per storage/topics/tharbad-30/postbake.md.", "source": "storage/topics/tharbad-30/review1.md, Opus High review2.md and Codex high fixture-delta.md", "topic": {}, "recorded_by": "01a2bf6d-8c74-79d2-83a6-f602c358202f"}
---

# MAPEDIT.1804 — Tharbad aligned Shadows junction and inner building plots

## Request

“I guess you can start redesigning.” Prior direction “I really do not like all this uneven connections”

## Acceptance

- Align the yard, guild and shop above the northern street row, keep compact mansion east of yard with west wall bare. Fit internal plots on south bank per “Why not use the inner space instead?” Keep four pursuit circuits and the south gate.
- Preserve exits, walls, circulation and passage through both river gates.

## Validation

Capture rooms: 11520 11517 11502

Use the 2026-12-29 Tharbad narrow-street study. The following table gives solved city coordinates. Use tools/place_by_hand.py for the hand layout. Verify both the separate frames and the resulting streets. Undo this batch by reverting its source changes.

```
room | before | after (SW x,y,width,height in space:tharbad; storey unchanged)
11502 | [215.5, -196.5, 1.0, 1.0] | [215.75, -196.5, 0.75, 1.0]
11504 | [214.5, -197.5, 1.0, 1.0] | [214.5, -197.5, 1.0, 0.75]
11512 | [210.5, -196.5, 1.0, 1.5] | [210.5, -196.5, 1.0, 1.5]
11515 | [214.5, -195.5, 1.0, 1.0] | [214.5, -195.25, 1.0, 0.75]
11517 | [210.5, -195.0, 1.0, 0.75] | [210.5, -195.0, 1.0, 0.5]
11519 | [208.5, -194.5, 1.5, 1.0] | [208.5, -194.5, 1.0, 1.0]
11520 | [210.0, -194.25, 1.0, 0.75] | [209.5, -194.5, 1.0, 1.0]
11521 | [211.0, -194.25, 1.5, 0.75] | [210.5, -194.5, 1.0, 1.0]
11522 | [212.5, -194.5, 1.0, 1.0] | [211.5, -194.5, 2.0, 1.0]
11555 | [210.5, -193.5, 1.0, 1.0] | [209.5, -193.5, 1.0, 1.0]
11556 | [211.5, -193.5, 1.0, 1.0] | [210.5, -193.5, 1.0, 1.0]
11557 | [209.5, -193.5, 1.0, 1.0] | [208.5, -193.5, 1.0, 1.0]
```

## Note 2026-12-30

2026-12-30 steering from user: “Add filler fouses in all free spots. Continue with the great work. If needed do API based reviews, comparisons and research.” Survey all remaining inside-wall spaces and fit houses wherever dry and free, keeping PK paving, water and exits. Next track per user “Will you start the sewers redesign after tharbad upper part?” after upper handoff, sewer entry north then down.

## Note 2026-12-30

User 2026-12-30 “Use the house kit worker sessions for all implementations. Give it full and strict execution plans, review its work. You are the architect!” From here the Tharbad session owns the plans and review. House Kit workers own all remaining execution, starting from 33764a8a0d.

## Note 2026-12-30

User 30 December “Keep pushing, Also use opus high worker on arch HIgh worker”. Assigned second independent review of dock and Knife, roofs and infill to High Worker on Arch with Opus High, accepted ecb01bd4c31f. First review by Codex. Both before Godot, House Kit still owns implementation. Solved c7e4146aec shows 39 intended room changes and zero unexpected changes. Check updated main sentry floor before clearance.

## Independent review 2026-12-30 · c633952e16a9 · city_review

- reviewer: city_review
- model: Codex
- day: 2026-12-30
- sha: c633952e16a9
- verdict: land
- check: test_tharbad_details.py, test_tharbad_small.py, test_tharbad_small_baked.py
- measured: Three straight 16 m connections, 10 dry infill sites and 26 houses at distance.
- remaining: Shared package bake, first looks and traversal per storage/topics/tharbad-30/postbake.md.
- source: storage/topics/tharbad-30/review1.md, Opus High review2.md and Codex high fixture-delta.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f
