---
id: "FIX.2414"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "On the world of the shared city bake test_house_drawers_ratchet and test_havens_small_landmarks pass"}
topic_plan: "self"
fast_check: "tests/test_house_drawers_ratchet.py"
deep_check: "elven_roofs.py planned again on the baked world gives the same list"
track: "House kit track"
landed: "c2f53aeb9073 2027-01-01"
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2414 — Regenerate the elven roofs for the joined elven houses, and the Havens miniatures with them
## Goal and scope

Request: the user, 2026-12-31: "And fix the test" (`test_the_elven_roofs_are_planned_on_this_map`). Found when the one_roof keys of FIX.2406 began to bind: 17 rooms of elven houses stand in one building with their neighbours, but their roofs were planned before.
Outcome: `data/house_kit/elven_roofs.json` is planned again on the sides of the shared city bake, and the Havens miniatures are built from that list. Not in it: new roof shapes, other towns.
Depends on: FIX.2406 (landed, baked in bake1231b); the shared city bake of `integration/cities-0101`
Constraints: the list is a bake input (step 3l) and lies in the fingerprint of the miniatures, so list, miniatures and bake go together

Fact and owner: the list is written by `tools/house_lab/elven_roofs.py` only, never by hand

## Acceptance

- 17 roofs of the list change: no inner gable is left between rooms of one house. Homes and houses stay as they were.
- 1361 (the farmhouse's entranceway) has no elven roof of its own beside the farmhouse's lid.
- The elven roofs planned on the baked world of the shared city bake are the same as the list, byte for byte.
- `havens_harlond*` and `havens_forlond*` are built from this list and `tests/test_havens_small_landmarks.py` passes.
- Postponed: `test_the_elven_roofs_are_planned_on_this_map` and `test_no_known_room_comes_to_an_old_drawer` compare with the baked world in the checkout. They stay red until the shared city bake is in, and must pass on it; only then is this ticket closed.

## Validation

`tests/test_house_drawers_ratchet.py`, `tests/test_havens_small_landmarks.py`
Capture rooms: 1502 1592 1692 1734 1958, after the bake.

## Decisions and evidence

The list was planned on the world of bake1231b, and planned again on the sides laid in memory from the shared branch: the same bytes.

## Handoff / resume

Updated: 2026-12-31
Commit: `integration/cities-0101`: list 4635807d9b, Havens miniatures 7e70393d42
Implemented: the list and the Havens miniatures (six model files)
Validation: `test_havens_small_landmarks` passes; the two tests named under Acceptance wait for the bake
Next action: after the shared city bake run `tests/test_house_drawers_ratchet.py` on its world
Blockers / unverified: the bake; no picture

## The task as first written

Depends on FIX.2406 (one_roof keys bind) being baked.

Problem: since the one_roof keys bind, 17 rooms of elven houses in hidden-passage, elven-village-2 and the-grey-havens stand in one building with their neighbours, but data/house_kit/elven_roofs.json was planned before: it keeps inner gables between them, and 1361 (entranceway farmhouse) still has an elven roof of its own beside a kit lid.
Do: after a bake with the one_roof fix, run tools/house_lab/elven_roofs.py on the new world. Then rebuild assets/house_parts/small_towns/havens_harlond*.glb and havens_forlond*.glb (tools/house_lab/havens_small.py --world=<baked world> --half=both, with their import records and stand-ins): elven_roofs.json is in their fingerprint, so tests/test_havens_small_landmarks.py fails until they are. Decide 1361: regenerating drops its elven roof (the joined house reads mannish), so lid all five rooms in own_lids.py and remove FARMHOUSE_BARE.
Look: the Grey Havens miniature and houses 1502/1503, 1592/1593, 1599-1604, 1692/1693, 1701/1702, 1734/1735, 1958/1959.
Cost: the file is a bake input (step 3l), so it rides on a planned bake; the miniatures need a baked world first.

## Note 2026-12-31

test_house_drawers_ratchet is red on main 2081f0838b because of this: test_the_elven_roofs_are_planned_on_this_map and test_no_known_room_comes_to_an_old_drawer list the elven rooms (1361, 1502, 1503, 1592 and others). Also named in FIX.2357.

## Note 2026-12-31

2026-12-31: the user: "And fix the test" (test_the_elven_roofs_are_planned_on_this_map). The fresh list was made on the world of bake1231b (key b9cf47c4): 17 roofs change, the roof of 1361 goes, homes and houses stay. The bake reads the list, so it goes with the shared city bake.

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
