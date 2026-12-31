---
id: "MAPEDIT.1832"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House Kit New"
track: "House kit"
verification: {"visual": "After a bake 102594, 102596, 108508, 113516, 119736 and 116673 show the fence, hedge, rail or thorns the acceptance lists"}
worker_size: "medium"
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_specs_apply tests.test_side_kinds"
deep_check: "bake and pictures of the six rooms"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
stage: "in-progress"
branch: "fix/walls-fornost-1231"
worktree: "mume3d-hk-fornost"
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-fornost", "branch": "fix/walls-fornost-1231", "started": "2026-12-31T13:54:59Z"}
---

# MAPEDIT.1832 — Fornost: garden fences, railings and hedges where house walls belong to no building

## Request

Request: the user, 2026-12-31, of closed sides: "There should be either fence, palisade or city wall - some humaine side blocking entrance visually, if ther eis none. Thats it". Part of the House kit repair of walls and planned houses.
Rooms / stable keys: 102594, 102596, 108508 (gardens), 113516 (Tower Balcony), 119736 (Flowery Terrace), 116673 (Twisted Path).
Expected result: loose house walls that belong to no building become what the room's words name.

## Acceptance

- A Decorative Garden 102594 has a fence east, west and south; the way south stays.
- A Nice Garden 102596 has a fence east and west and a hedge south.
- A Secluded Garden 108508 has a fence south and a hedge west; the way west stays.
- Tower Balcony 113516 has a wooden rail east, south and west; Flowery Terrace 119736 a pale rail north, south and west.
- Twisted Path 116673 has thorns north and south.
- Every other side of Fornost stays as it is.
- Known limit: seen from the street the three gardens keep their kit walls, drawn by `garden_house` in `src/runtime/rooms/legend_house.gd`.

## Validation

`python3 -m unittest tests.test_specs_apply tests.test_side_kinds tests.test_side_hand tests.test_small_places_walls`
Capture rooms: 102594, 102596, 108508, 113516, 119736, 116673, after a bake.

## Edit and acceptance

Fact and owner: spec `tools/place_by_hand/fornost_garden_sides.json` (tools/place_by_hand.py) and four `fornost-` entries in `data/overlays/sides_hand.json` (tools/side_kinds.py --add-line)
Undo: revert the commit on `fix/walls-fornost-1231`, or drop the entries named above one by one (each says its own undo).
Dependencies / unresolved choices: the branch needs a bake; shares no row with MAPEDIT.1829 (same file `sides_hand.json`, other entries).

## Result and handoff

Geometry acceptance: shown in memory with the bake's own functions over all 8,824 faces of Fornost, the Blue Mountains, the Lhun Valley and the Road to Fornost: 17 faces change, no way opens or closes.
Not checked: the Godot placement guard, the gate, any picture, the pieces after a real bake, ivy and silver on the terrace rail (a stand-in).
Visual acceptance: not inspected.
