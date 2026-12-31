---
id: "MAPEDIT.1834"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House Kit New"
verification: {"visual": "After a bake 8066, 119443, 99000, 114374, 115658, 8003, 8020 and 96845 show what the acceptance lists"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_specs_apply tests.test_side_kinds"
deep_check: "bake and pictures of the named rooms"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
stage: "handed-over"
branch: "fix/walls-rivendell-1231@d1abfe016a"
worktree: "mume3d-hk-rivendell"
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-rivendell", "branch": "fix/walls-rivendell-1231@d1abfe016a", "started": "2026-12-31T14:08:14Z"}
---

# MAPEDIT.1834 — Rivendell: hedges, railings and timber fronts where house walls belong to no building

## Request

Request: the user, 2026-12-31, of closed sides: "There should be either fence, palisade or city wall - some humaine side blocking entrance visually, if ther eis none. Thats it". Part of the House kit repair of walls and planned houses.
Rooms / stable keys: 8003 mume:5714375, 8020 mume:14818248, 8066 mm:8066, 96845 mume:1647928, 99000 mume:8156261, 114374 mm:114374, 115658 mume:8905389, 119443 mm:119443.
Expected result: loose stone house walls that belong to no building become what the room's words name.

## Acceptance

- Magnolia's House 8066 has a balustrade on all four sides.
- A Terrace 119443 has a balustrade north and south and nothing west ("no wall on the western side, not even a rail").
- Earile's Garden of Meditation 99000 has hedges on all four sides; the way south stays open between two posts.
- Mangkubumi's Garden 114374 has hedges north, east and west; the way east stays open; the hut's house front faces the garden and its panelling the room.
- Tindomiel's Garden of Twilight 115658 has a hedge north; the way north stays open.
- 8003 south shows the cloth wall of the pavilion 18155, not a stone wall.
- 8020 north and 96845 north show timber fronts (cottage 95144 "made of wooden beams", 96846 A Small Wooden Building); their ways stay.
- Every other side of these six spaces stays, but for corner posts of 18155 and 96845 and the thicket of 115658 east and west.

## Validation

`python3 -m unittest tests.test_specs_apply tests.test_side_kinds tests.test_side_hand tests.test_small_places_walls`
Capture rooms: 8003, 8020, 8066, 96845, 99000, 114374, 115658, 119443, after a bake.

## Edit and acceptance

Fact and owner: spec `tools/place_by_hand/rivendell_wall_sides.json` (tools/place_by_hand.py), written to `data/overlays/layout_hand.json`.
Undo: revert the commit on `fix/walls-rivendell-1231`, or drop a line of the spec (each says its own undo).
Dependencies / unresolved choices: takes back the stone that MAPEDIT.1596 set on 2026-12-29 at 8020 north, 96845 north and 115658 north, because the words name wood or a garden. Shares no row with MAPEDIT.1801 or FIX.2333.

## Result and handoff

Geometry acceptance: shown in memory with the bake's own functions over the six spaces: 24 sides change, 397 stay, no way opens or closes.
Not checked: the Godot placement guard (the spec was applied without it), the gate, any picture, the pieces after a real bake, the outer timber of 96846.
Found refresh: pending; `data/overlays/found.json` is not on the branch.
Visual acceptance: not inspected.
