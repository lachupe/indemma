---
id: "MAPEDIT.1526"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit"
verification: {"visual": "From End of a Forest Road (21821) the city stands north across a strip of fosse, about one and a half times as large as before, and walking 21829, 21830, 21823, 21824 goes once round the city."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "tests/test_city_fosse_ring.py"
deep_check: "Pictures of the named rooms after the next bake, near and from above"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "feat/lorien-city-1224"
worktree: "mume3d-lorien"
stage_note: "Assigned to House kit on the user's word (2026-12-24); in work"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-lorien", "branch": "feat/lorien-city-1224", "started": "2026-12-24T21:49:37Z"}
---

# MAPEDIT.1526 — Caras Galadhon stands in the middle of its fosse: the four Deep Fosse rooms as narrow strips round the city, 24 x 20 m

## Request

Request: "We have an issue with lorien that there is like no place for the city cell and miniature." Of the city in the middle of its four
fosse rooms: "Go for it" (the user, 2026-12-24, through the coordinator of FEAT.751).
Rooms / stable keys: 21829, 21830, 21823, 21824 A Deep Fosse; 22495 A White Stone Road; 21821 End of a Forest Road (not moved).
Expected result: the city stands in the middle of the 2 x 2 cells, the four fosse rooms are its moat, no other room moves.

## Acceptance

- From End of a Forest Road (21821) the city stands north across a strip of fosse, about one and a half times as large as before.
- Walking 21829, 21830, 21823, 21824 goes once round the city; every way leads where it led.
- The green wall is one closed ring, also over the gate; no piece of it stands in front of the line ("The earthwall should not be broken and piece of it should not come out to the front.", the user, 2026-12-25).
- The road reaches the bridge 21954 from the south only ("road right now goes in to the bridge from the west, should be south", the user, 2026-12-25).

## Validation

Capture rooms: 21821 north, 21800 south, 21825 east, and 21823 along the strip.
`tests/test_city_fosse_ring.py`: the ring lies round the bed without a gap, no room stands on the bed, every way meets, the way in crosses one strip.

## Edit and acceptance

Batch / shared handoff: FEAT.751, branch `feat/lorien-city-1224`.
Fact and owner: room.hand_position and the space's front portal: `tools/place_by_hand.py`, spec `hand_mapedit.1526_caras_galadhon_fosse.json`.

| Room | Before: middle, size | After: middle, size |
|---|---|---|
| 21829 A Deep Fosse | 440, -156.25; 16 x 8 m | 440.375, -155.875; 28 x 4 m (north strip) |
| 21830 A Deep Fosse | 441, -156; 16 x 16 m | 441.375, -156.5; 4 x 24 m (east strip) |
| 21823 A Deep Fosse | 441, -157; 16 x 16 m | 440.625, -157.375; 28 x 4 m (south strip) |
| 21824 A Deep Fosse | 440, -156.625; 16 x 4 m | 439.625, -156.75; 4 x 24 m (west strip) |
| 22495 A White Stone Road | 440, -155.75; 16 x 8 m | 440, -155.625; 16 x 4 m |
| the city, `space:lorien` | 440, -157.125; 16 x 12 m | 440.5, -156.625; 24 x 20 m |

| Room | Ways after the edit (all side by side) |
|---|---|
| 21829 | north 22495, east 21830, south 21824 |
| 21830 | west 21829, south 21823, east 21798 |
| 21823 | north 21830, west 21824, south 21822, east 21797 |
| 21824 | north 21829, east 21823, west 21825 |
| 22495 | north 21801, west 21828, south 21829 |
| 21821 | west 21820, east 21822, south 21816; north 21954: the city's own entrance (another frame, as before), over the strip 21823 |

Undo: take the spec's lines out; the older lines are in `arrows.json` (A004), `hand_20261118_lorien_room.json` and MAPEDIT.906.
Dependencies: the city's own small form (FEAT.691) takes the present model's place later.

## Result and handoff

Geometry acceptance: met in the Python layout; no lost line, no clash, no parted way.
Found refresh: pending (the hand layer changed), by its designated writer, before the bake.
Visual acceptance: not inspected; it shows only after a bake.
Branch / SHA: `feat/lorien-city-1224` @ 40dcaf480e.
Not checked: the Godot probe of `place_by_hand.py check` (run through the Python layout instead), the bake, a walk along the strips.
The white bridge in front of the city is not drawn by this edit, and the present model has its gate lane in its middle, 8 m east of the road's middle.

## Note 2026-12-24

Looked at by Mapedits 2026-12-24: nothing left to do here; the edit is on feat/lorien-city-1224 (40dcaf480e) and lands with FEAT.751: found refresh, bake, then a picture.

## Note 2026-12-25

Caras Galadhon's place (the four Deep Fosse rooms 21829, 21830, 21823, 21824 as strips, road 22495, city 24 x 20 m) is on feat/lorien-city-1224 @ bc85e492e4, tests green as in FEAT.751. Waits for the bake: the bed of the city (the level where it claims four cells that hold rooms) and the 4 m strips' banks, unproven until then. The bridge 21954 into the city is not drawn with the new model (its room turns; see FEAT.751).
