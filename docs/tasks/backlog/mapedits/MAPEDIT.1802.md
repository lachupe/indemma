---
id: "MAPEDIT.1802"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Tharbad reshaping"
verification: {"visual": "Use the balanced 28 m Knife. Keep hidden entrances, upstairs window and movement intact. Dock moves 8 m east with 11597 facing it, 11596 centred per \u201cin 11596 it may be ok to stay centered\u201d. Inspect water and both banks."}
topic_plan: "self"
fast_check: "Solve layout and check every changed edge, both ways, plus plot fit and spec drift."
deep_check: "Package bake and inspect full approaches, collision and group placement at the revised streets and river."
stage: "handed-over"
branch: "mapedit/tharbad-city-30"
worktree: "mume3d-tharbad-city-30"
stage_note: "Combined Tharbad branch. House Kit completed changes. Coordinator request follows gate on final tip. Shared bake and first looks per storage/topics/tharbad-30/postbake.md remain."
assignment: {"session": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "name": "Tharbad reshaping", "machine": "archalpha", "worktree": "mume3d-tharbad-city-30", "branch": "mapedit/tharbad-city-30", "started": "2026-12-30T09:10:21Z"}
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "6f05406a", "Tharbad reshaping"]
review: {"reviewer": "city_review", "model": "Codex", "day": "2026-12-30", "sha": "c633952e16a9", "verdict": "land", "check": ["test_way_window_clear.py", "test_tharbad_small_baked.py"], "measured": "Golden Knife door 8 m south of the square centre, 11597 centred 4 m off deck.", "remaining": "Shared package bake, first looks and traversal per storage/topics/tharbad-30/postbake.md.", "source": "storage/topics/tharbad-30/review1.md, Opus High review2.md and Codex high fixture-delta.md", "topic": {}, "recorded_by": "01a2bf6d-8c74-79d2-83a6-f602c358202f"}
---

# MAPEDIT.1802 — Tharbad Snake Alley, Golden Knife and the eastward dock

## Request

“I guess you can start redesigning.” Prior direction “The mailoffice may be moved into the eastern room. Its current room squeezes (or stays about the same) and the southern Inn house moves as much east as possible, freeing about half a room to the west. This way dock may move more to the east.”

## Acceptance

- Use the balanced 28 m Knife. Keep hidden entrances, upstairs window and movement intact. Dock moves 8 m east with 11597 facing it, 11596 centred per “in 11596 it may be ok to stay centered”. Inspect water and both banks.
- Preserve exits, walls, circulation and passage through both river gates.

## Validation

Capture rooms: 11565 119659 11597

Use the 2026-12-29 Tharbad narrow-street study. The following table gives solved city coordinates. Use tools/place_by_hand.py for the hand layout. Verify both the separate frames and the resulting streets. Undo this batch by reverting its source changes.

```
room | before | after (SW x,y,width,height in space:tharbad; storey unchanged)
11548 | [209.5, -189.5, 1.0, 1.0] | [209.5, -189.25, 1.0, 0.75]
11549 | [210.5, -189.5, 1.0, 1.0] | [210.5, -189.25, 1.0, 0.75]
11550 | [211.5, -189.5, 1.0, 1.0] | [211.5, -189.25, 1.0, 0.75]
11552 | [208.5, -191.0, 1.0, 0.5] | [208.5, -191.0, 1.5, 0.75]
11553 | [208.5, -191.5, 1.0, 0.5] | [208.5, -191.5, 1.5, 0.5]
11558 | [209.5, -191.5, 2.0, 0.5] | [210.0, -191.5, 1.75, 0.625]
11559 | [209.5, -191.0, 2.0, 0.5] | [210.0, -190.875, 1.75, 0.625]
11560 | [209.5, -191.5, 2.0, 0.5] | [210.0, -191.5, 1.75, 0.625]
11561 | [209.5, -191.0, 2.0, 0.5] | [210.0, -190.875, 1.75, 0.625]
11562 | [211.5, -191.5, 1.0, 1.0] | [211.75, -191.5, 0.75, 1.25]
11563 | [211.5, -190.5, 1.0, 1.0] | [211.5, -190.25, 1.0, 1.0]
11564 | [210.5, -190.25, 1.0, 0.75] | [211.0, -190.25, 0.5, 1.0]
11565 | [209.5, -190.5, 0.5, 1.0] | [209.5, -190.25, 1.0, 1.0]
11566 | [210.0, -190.5, 0.5, 1.0] | [210.5, -190.25, 0.5, 1.0]
11596 | [209.5, -192.5, 3.0, 1.0] | [210.0, -192.5, 2.5, 1.0]
11597 | [208.5, -192.5, 1.0, 0.5] | [208.5, -192.5, 1.5, 0.5]
119658 | [208.5, -190.5, 1.0, 1.0] | [208.5, -190.25, 1.0, 0.75]
119659 | [208.5, -192.0, 1.0, 0.5] | [209.0, -192.0, 1.0, 0.5]
```

## West gate fit

The west side of the revised pier was dry at all 16 samples. Keep the outside gate face and extend room 11598 eastward by half a cell to [207.5,-192.5,1.5,1]. Room 11597 becomes [209,-192.5,1,0.5], so the centre is exactly 4 m off the new dock. 11596 stays centred. This supersedes these two rows in the study. All 16 samples now share the river and the north exit meets the pier.

## Independent review 2026-12-30 · c633952e16a9 · city_review

- reviewer: city_review
- model: Codex
- day: 2026-12-30
- sha: c633952e16a9
- verdict: land
- check: test_way_window_clear.py, test_tharbad_small_baked.py
- measured: Golden Knife door 8 m south of the square centre, 11597 centred 4 m off deck.
- remaining: Shared package bake, first looks and traversal per storage/topics/tharbad-30/postbake.md.
- source: storage/topics/tharbad-30/review1.md, Opus High review2.md and Codex high fixture-delta.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f
