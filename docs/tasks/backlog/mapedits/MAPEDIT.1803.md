---
id: "MAPEDIT.1803"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Tharbad reshaping"
verification: {"visual": "Thirsty Ranger\u2019s extends 6 m east including both roofs. Keep the 10 m street, stairs and roof circuit. Restore 11573 above the vaulted gate without obstructing water per \u201cThe alley may be a well full room above east gate, isnt it?\u201d"}
topic_plan: "self"
fast_check: "Solve layout and check every changed edge, both ways, plus plot fit and spec drift."
deep_check: "Package bake and inspect full approaches, collision and group placement at the revised streets and river."
stage: "handed-over"
branch: "mapedit/tharbad-city-30"
worktree: "mume3d-tharbad-city-30"
stage_note: "Combined Tharbad branch. House Kit completed changes. Coordinator request follows gate on final tip. Shared bake and first looks per storage/topics/tharbad-30/postbake.md remain."
assignment: {"session": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "name": "Tharbad reshaping", "machine": "archalpha", "worktree": "mume3d-tharbad-city-30", "branch": "mapedit/tharbad-city-30", "started": "2026-12-30T09:10:25Z"}
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "6f05406a", "Tharbad reshaping"]
review: {"reviewer": "city_review", "model": "Codex", "day": "2026-12-30", "sha": "c633952e16a9", "verdict": "land", "check": ["roads_smoke", "test_edges_sides.py", "test_plots.py", "roof_walk_smoke"], "measured": "Dry shared opening 4 m north of middle, 22 m roofs, both directions tested.", "remaining": "Shared package bake, first looks and traversal per storage/topics/tharbad-30/postbake.md.", "source": "storage/topics/tharbad-30/review1.md, Opus High review2.md and Codex high fixture-delta.md", "topic": {}, "recorded_by": "01a2bf6d-8c74-79d2-83a6-f602c358202f"}
---

# MAPEDIT.1803 — Tharbad Old Tower Street, enlarged inn roofs and vaulted Back Alley

## Request

“I guess you can start redesigning.” Prior direction “Same as well about the 11528, 11527, we could give more room to the internal inn rooms.”

## Acceptance

- Thirsty Ranger’s extends 6 m east including both roofs. Keep the 10 m street, stairs and roof circuit. Restore 11573 above the vaulted gate without obstructing water per “The alley may be a well full room above east gate, isnt it?”
- Preserve exits, walls, circulation and passage through both river gates.

## Validation

Capture rooms: 11527 11582 11573

Use the 2026-12-29 Tharbad narrow-street study. The following table gives solved city coordinates. Use tools/place_by_hand.py for the hand layout. Verify both the separate frames and the resulting streets. Undo this batch by reverting its source changes.

```
room | before | after (SW x,y,width,height in space:tharbad; storey unchanged)
11527 | [215.5, -190.5, 1.0, 1.0] | [215.875, -190.5, 0.625, 1.0]
11528 | [215.5, -189.5, 1.0, 1.0] | [215.875, -189.5, 0.625, 1.0]
11532 | [214.5, -190.5, 0.5, 1.0] | [214.5, -190.5, 0.75, 1.0]
11533 | [215.0, -190.5, 0.5, 1.0] | [215.25, -190.5, 0.625, 1.0]
11573 | [216.5, -192.0, 1.0, 0.5] | [216.5, -192.5, 1.0, 1.0]
11582 | [214.5, -189.5, 1.0, 1.0] | [214.5, -189.5, 1.375, 1.0]
11584 | [214.5, -190.5, 1.0, 1.0] | [214.5, -190.5, 1.375, 1.0]
11589 | [214.5, -190.5, 1.0, 1.0] | [214.5, -190.5, 1.375, 1.0]
116474 | [214.5, -189.5, 1.0, 1.0] | [214.5, -189.5, 1.375, 1.0]
```

## Independent review 2026-12-30 · c633952e16a9 · city_review

- reviewer: city_review
- model: Codex
- day: 2026-12-30
- sha: c633952e16a9
- verdict: land
- check: roads_smoke, test_edges_sides.py, test_plots.py, roof_walk_smoke
- measured: Dry shared opening 4 m north of middle, 22 m roofs, both directions tested.
- remaining: Shared package bake, first looks and traversal per storage/topics/tharbad-30/postbake.md.
- source: storage/topics/tharbad-30/review1.md, Opus High review2.md and Codex high fixture-delta.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f
