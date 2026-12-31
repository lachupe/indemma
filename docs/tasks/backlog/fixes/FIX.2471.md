---
id: "FIX.2471"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House Kit New"
verification: {"visual": "Gardens and yards of the Grey Havens are closed by hedges, fences or low railings and no longer by loose house walls"}
topic_plan: "self"
fast_check: "tests/test_havens_open_walls.py"
deep_check: "bake in memory of the changed sides, then a walk through 1677, 1635, 1690, 1770 and 1679 on the baked world"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
stage: "handed-over"
branch: "fix/walls-havens-1231@8ce8fab81d"
worktree: "mume3d-hk-havens"
stage_note: "Review, landing gate, bake and picture are open"
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-havens", "branch": "fix/walls-havens-1231@8ce8fab81d", "started": "2026-12-31T14:07:09Z"}
---

# FIX.2471 — Grey Havens: loose house walls around gardens, yards and streets that belong to no house
## Goal and scope

Request: the user, 2026-12-31: "So, how do we fix all of this? A) the rule of random things getting walls? b) properly assigning walls? c) fixing the 5 cities?" Rule for closed sides: "There should be either fence, palisade or city wall - some humaine side blocking entrance visually, if ther eis none. Thats it".
Outcome: every closed side of a Grey Havens garden, yard or street stands as what the room's words name: a hedge, a fence, a railing, or the wall that belongs there. House bays stay only where a house, the city wall or the words ask for them, or where no data row can change them yet. Not in it: planned houses behind the street fronts, changes to the wall kits beyond four low garden walls, new art.
Depends on: FIX.2463 (which house a wall belongs to)
Constraints: ADR 0505 (who owns a side); hand rows only; no side is opened, no room loses its closure

Fact and owner: `side.house_wall_owner`, `bake/side_pieces/wall_owners.py` (not changed here)

## Acceptance

- Hedges close 1624 south, 1635 north, 1666 south, 1677 west, 1683 west, 1694 south, 1760 north, 1775 west and 119419 north, south and west.
- Fences close 1690 north, east and south, 1695 north, 1635 east, 1684 south, 1698 south, 1730 west, 1761 south and 1770 north, east and west.
- Low railings stand at 1679 west and along the part of 1678 east that has no house behind it; the house front beside it stays.
- Low garden walls (1.6 m) stand beside the ways at 1614 north and south, 1616 south, 1637 north, 1745 north, 1747 south, 1774 north and south; the house fronts beside them stay.
- No open way of these rooms is closed and no closed side is left open.

## Validation

`tests/test_havens_open_walls.py`, `tests/test_havens_child_walls.py`.

Capture rooms: 1677 1635 1690 1770 1679

## Decisions and evidence

Every side with its words, decision and state: `<storage>/topics/bree-check-1231/grey-havens/DECISIONS.tsv`.
Dropped from the list after a trial: 1677 east (a hedge there changed the door of the home beside it) and 1699 south (the fence was also drawn on the open way beside it); both keep their walls.
Low garden walls: four keys under `returns` `low` in `data/props/wall_kits.json`; each names one stretch, so no other side changes.
Decided: 1122 south and 1365 north keep their one drystone line.

## Handoff / resume

Updated: 2026-12-31
Commit: fix/walls-havens-1231 @ 8ce8fab81d61907fbd9dd5d399d8325163d24c35
Implemented: 28 sides (12 hedge, 14 fence, 2 railing) as rows in `data/overlays/layout_hand.json`, with fence lines `fix2471-havens-*` in `data/overlays/sides_hand.json`; specs `tools/place_by_hand/havens_open_sides_1231_*.json`. 8 more sides (four shared stretches) as low garden walls in `data/props/wall_kits.json`.
Validation: the bake's own edge and side functions run in memory over the baked store: the listed sides change from house bays to hedge, fence or railing, no door and no opening changes, 12 control sides stay the same. For the low walls all 381 side records of the four Havens spaces were compared before and after: only the four stretches differ, none opens. The shore growth at 1716 east and 1717 north gets another mix beside the beach fences and stays closed. `test_havens_open_walls`, `test_havens_child_walls`, `test_specs_apply`, `test_hand_layers`, `test_side_compose`, `test_side_hand`, `test_bake_inputs_contract` pass. `test_overlay_check` has one failure, which the base has as well.
Next action: independent review, landing gate, then a bake and a walk through the capture rooms
Blockers / unverified: not baked, no picture, landing gate not run, no review recorded
