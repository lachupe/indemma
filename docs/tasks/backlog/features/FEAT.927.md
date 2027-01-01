---
id: "FEAT.927"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Each home is one house inside and out by the words of its room, with windows, clear walks and no older wall or roof beside it"}
topic_plan: "self"
fast_check: "tests/test_whole_houses.py, tests/test_whole_size.py and tests/test_old_kit_list.py"
deep_check: "tests/whole_house_smoke.gd on the shipped world, and views of the approach, the arrival and the way back of each home"
track: "House kit"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
landed: "f551fccc22aa 2027-01-01"
stage: "live"
stage_note: "Missing to close: an independent review; camera unclear: the text of FEAT.927 names FIX.1292; say whose request it is with task_index.py set FEAT.927 --request=ID, or --drop-request=ID --note=WHY where it is only quoted; a named check (a test_*.py, *_smoke or indemma-libs:TestName that proves it)"
---

# FEAT.927 — First homes of the building study: a small hut, a humble home, a cosy smial

## Goal and scope

The user, 2026-12-31: "Ok, shall we do the first study and install its homes first?" and "The sizes of the inside do not match one to one the sizes of the outside. We can use the space".

Three homes, each reviewed before the next: 973 A Small Hut (Lhûn), 9547 Humble Home (Beornings), 118124 Cosy Smial with its Wine Cellar 118125 (Old East Road).
They are built the way of the one-room houses of FIX.1292: one form by the words of the room (data/house_kit/whole_forms.json), one plan inside and on the land.
Capture rooms: 972, 973, 9546, 9547, 117736, 118124, 118125

## Acceptance

- Each home follows the words of its room; what the words do not say is marked as our choice.
- No older wall kit or roof draws beside the new one, every way stays as it was, and the walk from each way to the middle is clear.
- The approved grass outside of the smial stays.
- What needs a bake goes in together with that bake (see "Bake and branches").

## Bake and branches

- The furniture (973, 4750, 2044, 14358, 1389, 8558, 120206, 10991, 113070) and the whole of 9547 need the bake steps 8t (props), people and world, and one
  refresh of the found layer (`tools/found_refresh.sh`, for the roof of 9547) before the gate and the bake. The refresh may wake more steps; not measured.
- They go in together with that bake, the plans included: without it 973 and 4750 have chimneys over no hearth and 9547 is a closed house over an open room.
- Branches: `feat/first-homes-1231` (the house of 973) and, on top of it, `feat/first-homes-baked-1231` (all of the above, and the place of stoves and
  hearths under their chimneys). The second holds the first. The smial (118124, 118125) is a separate branch of another worker and keeps this ticket open.
- After the bake: tests/test_whole_houses.py without skips for 9547, and tests/whole_house_smoke.gd (`check_fire_under_chimney`).

## Validation

Fast check: tests/test_whole_houses.py, tests/test_whole_size.py, tests/test_old_kit_list.py.

Deep check: tests/whole_house_smoke.gd on the shipped world, and views of the approach, the arrival, the way back and the house from above; for the smial both landings of the stair.
