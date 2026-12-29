---
id: "MAPEDIT.1633"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Tharbad reshaping"
verification: {"visual": "Give Shadows\u2019 Street, Snake Alley, Black Blood and Sharp Knife a mix of narrow approaches and wider turns inspired by Bree. Keep combat movement, hidden ways, corners, squares and main approaches clear."}
topic_plan: "self"
fast_check: "Offline map and geometry checks"
deep_check: "Inspect whole rooms and approaches after bake"
stage: "handed-over"
branch: "mapedit/tharbad-inn-29"
worktree: "mume3d-tharbad-inn-29"
stage_note: "Combined Tharbad branch. Verify after bake per <storage>/topics/tharbad-29/postbake.md. PK retreats around Snake and Shadows, concealed doors, north fronts and room_materials_smoke."
assignment: {"session": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "name": "Tharbad reshaping", "machine": "archalpha", "worktree": "mume3d-tharbad-inn-29", "branch": "mapedit/tharbad-inn-29", "started": "2026-12-29T11:47:55Z"}
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "Tharbad reshaping"]
review: {"reviewer": "riverreview-codex", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "1edb6208ae24", "verdict": "land", "check": ["test_tharbad_details.py", "test_hand_exits_meet.py"], "remaining": "Post-bake inspection. PK retreats around Snake and Shadows, concealed doors, north fronts and room_materials_smoke.", "source": "storage/topics/tharbad-29/river-review2.md", "topic": {}, "recorded_by": "01a2bf6d-8c74-79d2-83a6-f602c358202f"}
---

# MAPEDIT.1633 — Tharbad — Give side streets varied widths while keeping combat routes open

## Request

2026-12-29, Tharbad reshaping. “So, start reshaping Tharbad. Start with Chapman's Lane and work through the plan.”
## Acceptance

- Give Shadows’ Street, Snake Alley, Black Blood and Sharp Knife a mix of narrow approaches and wider turns inspired by Bree. Keep combat movement, hidden ways, corners, squares and main approaches clear.

## Validation

Capture rooms: 11510 11511 11518 11519 11502 11503 11515 11500 11514 11548 11549 11564 11563 11565 11535
Inspect the whole rooms and approaches after bake.

## Edit and acceptance

“Move the stable onto the bank and keep the river clear”

“Also the gate to the east should clear, The western part also needs a reshape, the river should clear the pier should be leading to the water as well.

The city needs a reshape!”

“But also look at the narrowness of the street, look at bree for inspiration. 

At the same time - this is an important PK city, used to be. So playable area should be well placed”

Use room words and measured widths in Bree. Preserve all exits, full squares and junctions. Keep frontage, door and corner clearance, including the Inner Yard edge, and do not move the riverside or main roads.
Undo by reverting the ticket change.

## Independent review 2026-12-29 · 1edb6208ae24 · riverreview-codex

- reviewer: riverreview-codex
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 1edb6208ae24
- verdict: land
- check: test_tharbad_details.py, test_hand_exits_meet.py
- remaining: Post-bake inspection. PK retreats around Snake and Shadows, concealed doors, north fronts and room_materials_smoke.
- source: storage/topics/tharbad-29/river-review2.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f
