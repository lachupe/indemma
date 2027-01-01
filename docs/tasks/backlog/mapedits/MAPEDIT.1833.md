---
id: "MAPEDIT.1833"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
track: "House kit"
verification: {"visual": "After a bake no house stands over 744 and brush closes it east and west"}
worker_size: "small"
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_specs_apply tests.test_house_model_owner"
deep_check: "bake and pictures of 744, 745 and 543"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
landed: "e09036b5b7ec 2027-01-01"
user_word: {"quote": "CLose all tickets in verify state", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# MAPEDIT.1833 — Blue Mountains: no house on the slope above the mine entrance

## Request

Request: planned houses follow the room's words (House kit repair, 2026-12-31).
Rooms / stable keys: 744 Above a Mine Entrance.
Expected result: no house on the slope above the mine entrance; "This steep slope is covered with bushes and small trees".

## Acceptance

- No timbered house stands over 744.
- 744 has brush east and west and six low boulders north (about 1.2 to 1.5 high, one can look over them), with 2.9 m free where the way down goes to the mine mouth; the rocks of the mine below close the line itself. The way south stays open.
- The mine's mouth below (543, 545) stays as it is.

## Validation

`python3 -m unittest tests.test_specs_apply tests.test_house_model_owner tests.test_house_walls tests.test_one_building_rule tests.test_mine_slope_boulders`
Capture rooms: 744, 745, 543, after a bake.

## Edit and acceptance

Fact and owner: spec `tools/place_by_hand/blue_mountains_mine_slope.json` (tools/place_by_hand.py), the boulders as its `hand` props; the row of 744 dropped from `data/overlays/house_census.json` (tools/house_waves.py)
Undo: revert commits c972345a13 and 792bf121c8 on `fix/walls-fornost-1231b`, or drop the entries named above one by one (each says its own undo).
Dependencies / unresolved choices: the branch needs a bake. It has no line in `sides_hand.json` any more: that line laid nothing.

## Result and handoff

Geometry acceptance: shown in memory with the bake's own functions over all 8,824 faces of Fornost, the Blue Mountains, the Lhun Valley and the Road to Fornost: 17 faces change, no way opens or closes.
Not checked: the Godot placement guard, the gate, any picture, the pieces after a real bake, the land pad the house left under 744.
Visual acceptance: not inspected.

## Closed by the user, 2027-01-01

> CLose all tickets in verify state

Source: chat 2027-01-01. Recorded by unregistered.
