---
id: "FEAT.943"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "House Kit New"
verification: {"scenario": "The home is drawn by its two plans alone, one round leaf turns on each face, and every other stored house is byte-identical"}
topic_plan: "self"
fast_check: "tests/test_hill_home.py, tests/test_hobbit_plans.py, tests/test_smial_rooms.py"
deep_check: "tests/whole_house_smoke.gd and tests/test_doorway_kits_baked.py on the baked world"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
stage: "in-progress"
branch: "feat/hill-home-114933-0101"
worktree: "mume3d-hk-halls"
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-halls", "branch": "feat/hill-home-114933-0101", "started": "2027-01-01T17:17:03Z"}
---

# FEAT.943 — Pintsize's home 114933 as the first hobbit hill home, outside and inside
## Goal and scope

Request: the user, relayed 2027-01-01 by the coordinator of the house kit: "Oh, hobbit houses! Round doors, covered by green round hill?"; "I guess ratio is more important. Let the whole miniature look good, door very recognisable, but not necessarilly full person size"; "Doors are crucial and have to be part of the solution!"
Outcome: Pintsize's Modest Hobbit Home (114933) is a low hill of our own parts with one round door and one round window, and one small room inside, in place of the model hill, the board walls and the coded lid. No other house changes, and this is no general hobbit style.
Constraints: the legend home's entrance, parent, way and one-cell plot stay. The coordinator decided to replace the model hill; the user may still refuse before anything lands. ADR 0616 (no new place on an old drawer).

Fact and owner: house.whole_house, `tools/house_lab/whole_plan.py:inside`

## Acceptance

- Outside: one low hill that runs out into the ground, its door to one side of the middle, one leaf that turns, nothing still behind it, one window.
- Inside: one roofed room with a lid that lifts, a round doorway with the leaf on it, one window as the only light, a bed, a worktop and a cupboard.
- A test fails when the model hill, its door, the board walls or the coded lid draw this home again.
- Every other stored house file stays byte-identical.

## Validation

`tests/test_hill_home.py`, `tests/test_hobbit_parts.py`, `tests/test_hobbit_plans.py`, `tests/test_smial_rooms.py`.
After the bake: `tests/test_doorway_kits_baked.py`, `python3 -m tools.house_lab.whole_houses --check`, `tests/whole_house_smoke.gd`, `tests/wall_kits_smoke.gd`, `tests/door_leaf_kits_smoke.gd`, `tests/stand_ins_smoke.gd`, and views of the front, the back of the hill and the room with the door shut and open.

## Decisions and evidence

- The first commit of the branch stands on today's world with the square opening. The second makes the opening round and needs a bake: until then the plans ask for 2.0 x 2.0 and the world still holds 2.0 x 2.7.
- The square opening comes from the gate piece of the room's wall kit (`house_parts/bree/board-gate` in `data/doorway_openings.json`); the edges stage writes it to the way. The hand field `doorway_kits` of the room now names `hobbit_round_door`, whose gate is measured 2.0 x 2.0 and arched.

## Handoff / resume

Updated: 2027-01-01
Implemented: outside, inside, furniture, round doorway data, tests
Next action: the bake, then the views
Blockers / unverified: nothing was drawn in the game
