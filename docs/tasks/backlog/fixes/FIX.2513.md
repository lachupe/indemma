---
id: "FIX.2513"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2513 — Keep the eaves of the shared plain houses above their doorways and casings
## Goal and scope

Request: "Doors are crucial and have to be part of the solution! Visually also very important" and "I guess ratio is more important. Let the whole miniature look good, door very recognisable, but not necessarilly full person size" (the user, 2027-01-01).
Outcome: no roof, fringe included, hangs before an opening or a casing of the shared plain houses (`data/house_kit/plain`, 142 doorways). The eave is cut first, by at most a fifth of its reach; only what still lacks raises wall, lining and roof together. Pitch, sill, casing and the ground plan stay.
Depends on: FIX.2496 (the same rule for the whole houses and the homes).
Constraints: the plot of each design stays as the bake read it; only the height in `data/model_doors.json` changes.

## Acceptance

- No row of a roof stands before a doorway or its casing in any stored design, both jambs measured.
- The ground size of no design changes.

## Validation

`tests/test_kit_house.py` (no eave before a doorway, stored plans equal the built ones), `tests/test_model_doors_guard.py`, `tests/test_door_eaves.py`.
Owed after the bake: a look at a daub hall, the old byre and a ramshackle cottage from outside, shut and open.

## Decisions and evidence

- 20 designs change. Openings overlapped 25 -> 0, casings 27 -> 0.
- Most raised: byre-plank-old 0.77 m, the daub halls 0.62 to 0.65 m. The height cap of a house on the land draws those smaller (byre 7.9 %, halls 3.5 to 6.3 %).

## Handoff / resume

Updated: 2027-01-01
Commit: fix/2496-doors-headroom-0101 @ 6a6dffca85
Implemented: `tools/house_lab/plain_houses.py`, `tools/house_lab/door_view.py`, 20 stored designs and their sizes.
Validation: the tests above pass; no gate, bake or picture yet.
Next action: land with FIX.2496 in the next planned bake.
Blockers / unverified: whether the smaller drawn byre and halls are accepted.
