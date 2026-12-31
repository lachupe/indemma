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
fast_check: "python3 -m unittest tests.test_rivendell_wall_sides tests.test_specs_apply tests.test_side_kinds"
deep_check: "bake and pictures of the named rooms"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
stage: "handed-over"
branch: "fix/walls-rivendell-1231"
worktree: "mume3d-hk-rivendell"
stage_note: "test of one canvas at 8003 south; lands together with fix/bedroom-post-103763-1231"
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-rivendell", "branch": "fix/walls-rivendell-1231", "started": "2026-12-31T16:04:11Z"}
---

# MAPEDIT.1834 — Rivendell: railings, fences, a field wall and timber fronts where house walls belong to no building

## Request

Request: the user, 2026-12-31, of closed sides: "There should be either fence, palisade or city wall - some humaine side blocking entrance visually, if ther eis none. Thats it". Part of the House kit repair of walls and planned houses.
Rooms / stable keys: 8003 mume:5714375, 8020 mume:14818248, 8066 mm:8066, 96845 mume:1647928, 99000 mume:8156261, 114374 mm:114374, 115658 mume:8905389, 119443 mm:119443.
Expected result: loose stone house walls that belong to no building become what the room's words name.

## Acceptance

- Magnolia's House 8066 has a balustrade on all four sides.
- A Terrace 119443 has a balustrade north and south and nothing west ("no wall on the western side, not even a rail"); the ordinary one-way exit west goes down to The Courtyard 8014.
- Earile's Garden of Meditation 99000 has a balustrade north, east and west; south the Rivendell wall with its open gate stays, because no rail is laid beside a doorway.
- Mangkubumi's Garden 114374 has a balustrade north and west and a fence east beside its way (no railing is laid beside a doorway); the way east stays open; the hut's house front faces the garden and its panelling the room.
- Tindomiel's Garden of Twilight 115658 has the field wall of its other sides north too; the way north stays open; no field wall stands over another.
- 8003 south shows the cloth wall of the pavilion 18155, not a stone wall. Open: the cloth lies twice in one plane there, as it did before.
- 8020 north and 96845 north show timber fronts (cottage 95144 "made of wooden beams", 96846 A Small Wooden Building); their ways stay.
- Every other side of these six spaces stays, but for corner posts of 96845 east and west.

## Validation

`python3 -m unittest tests.test_rivendell_wall_sides tests.test_specs_apply tests.test_side_kinds tests.test_side_hand tests.test_small_places_walls`
Capture rooms: 8003, 8020, 8066, 96845, 99000, 114374, 115658, 119443, after a bake.

## Edit and acceptance

Fact and owner: spec `tools/place_by_hand/rivendell_wall_sides.json` (tools/place_by_hand.py), written to `data/overlays/layout_hand.json`.
Undo: revert the commit on `fix/walls-rivendell-1231`, or drop a line of the spec (each says its own undo).
Dependencies / unresolved choices: takes back the stone that MAPEDIT.1596 set on 2026-12-29 at 8020 north, 96845 north and 115658 north, because the words name wood or a garden. Shares no row with MAPEDIT.1801 or FIX.2333.

## Result and handoff

Geometry acceptance: shown in memory with the bake's own functions over the six spaces: 22 sides change, 399 stay, no way opens or closes.
`tests/test_rivendell_wall_sides.py` lays these sides without Godot: form of each side, no wall over another, closed sides closed, ways open. It is red on the rows of the base and on the first set of rows.
Open: 8003 south / 18155 north. The two rooms stand on two storeys and each storey draws the pavilion's cloth. No hand row takes one away. `side_kits.lone_face()` would have to leave out a face whose look is copied from the room across when that room is laid in the same frame. The test holds this as an expected failure.
Not checked: the Godot placement guard (the spec was applied without it), the gate, any picture, the pieces after a real bake, the outer timber of 96846.
Found refresh: pending; `data/overlays/found.json` is not on the branch.
Visual acceptance: not inspected.

## Note 2026-12-31

Lands together with fix/bedroom-post-103763-1231 (FIX.2483): there the canvas at 8003 south is laid once. tests/test_rivendell_wall_sides.py, now without an expected failure, fails on this branch alone (2 tests) and passes with that one.

## Note 2026-12-31

Mangkubumi's Garden 114374 north is a low balustrade that runs on from its west side, no longer a hedge alone (2026-12-31). Its east side has a fence beside its way.
