---
id: "FEAT.927"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "House Kit New"
verification: {"visual": "Each home is one house inside and out by the words of its room, with windows, clear walks and no older wall or roof beside it"}
topic_plan: "self"
fast_check: "tests/test_whole_houses.py, tests/test_whole_size.py and tests/test_old_kit_list.py"
deep_check: "tests/whole_house_smoke.gd on the shipped world, and views of the approach, the arrival and the way back of each home"
track: "House kit"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
stage: "in-progress"
branch: "feat/first-homes-1231"
worktree: "mume3d-hk-firsthomes"
stage_note: "973 first, then review"
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-firsthomes", "branch": "feat/first-homes-1231", "started": "2026-12-31T15:36:16Z"}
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
- Nothing here needs a bake; what does is listed for a later planned one.

## Validation

Fast check: tests/test_whole_houses.py, tests/test_whole_size.py, tests/test_old_kit_list.py.

Deep check: tests/whole_house_smoke.gd on the shipped world, and views of the approach, the arrival, the way back and the house from above; for the smial both landings of the stair.
