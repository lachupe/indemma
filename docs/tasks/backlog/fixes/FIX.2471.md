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
branch: "fix/walls-havens-1231@076e03dd16"
worktree: "mume3d-hk-havens"
stage_note: "Review of the two new commits, landing gate, bake and picture are open"
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-havens", "branch": "fix/walls-havens-1231@076e03dd16", "started": "2026-12-31T14:34:06Z"}
---

# FIX.2471 — Grey Havens: loose house walls around gardens, yards and streets that belong to no house
## Goal and scope

Request: the user, 2026-12-31: "So, how do we fix all of this? A) the rule of random things getting walls? b) properly assigning walls? c) fixing the 5 cities?" Rule for closed sides: "There should be either fence, palisade or city wall - some humaine side blocking entrance visually, if ther eis none. Thats it".
Outcome: every closed side of a Grey Havens garden, yard or street stands as what the room's words name: a hedge, a fence, a railing, or the wall that belongs there. House bays stay only where a house, the city wall or the words ask for them, or where no data row can change them yet. Not in it: planned houses behind the street fronts, changes to the wall kits beyond four low garden walls, new art.
Depends on: FIX.2463 (which house a wall belongs to)
Constraints: ADR 0505 (who owns a side); hand rows only; no side is opened, no room loses its closure

Fact and owner: `side.house_wall_owner`, `bake/side_pieces/wall_owners.py` (not changed here)

## Acceptance

- Hedges close 1624 south, 1640 north with 1683 south, 1666 south, 1677 west, 1683 west, 1694 south, 1760 north, 1775 west and 119419 north, south and west.
- Fences close 1690 north, east and south, 1695 north, 1635 east, 1635 north with 1636 south, 1684 south, 1698 south, 1730 west, 1761 south and 1770 north, east and west.
- Low railings stand at 1677 east, at 1679 west, on 1760 west beside the gate, and along the part of 1678 east that has no house behind it; the house front beside it stays.
- Low garden walls (1.6 m) stand beside the ways at 1614 north and south, 1616 south, 1637 north, 1745 north, 1747 south, 1774 north and south; the house fronts beside them stay.
- No open way of these rooms is closed and no closed side is left open.

## Validation

`tests/test_havens_closed_sides_1231.py` (each changed side has its closure, the ways beside stay open), `tests/test_havens_open_walls.py`, `tests/test_havens_child_walls.py`.

Capture rooms: 1677 1635 1690 1770 1679

## Decisions and evidence

Every side with its words, decision and state: `<storage>/topics/bree-check-1231/grey-havens/DECISIONS.tsv`.
1677 east has a railing and no hedge: a hedge there changed the door of the home beside it, the railing leaves that door as it was.
Dropped from the list after a trial: 1699 south (the fence was also drawn on the open way beside it); it keeps its wall.
1635 south keeps its wall because house 1634 and the buildings of Main Road 1628 stand on that line; its words name only the yard.
Needs code: the rest between 1681 south and 1683 north. It belongs to two rooms, so no railing row reaches it, `low` is not used where a face has its own kit, and a railing on 1683 north also takes the front of house 1687.
Changes along with the rows: one corner post more at 1641 north, 1761 north and the rests at 1628 north, 1669 south, 1637 west and 1680 west; one less at 1760 west beside the gate; another mix of shore growth at 1716 east and 1717 north. The 8 m rest north of 1635 is a hedge beside the fence.
Low garden walls: four keys under `returns` `low` in `data/props/wall_kits.json`; each names one stretch, so no other side changes.
Decided: 1122 south and 1365 north keep their one drystone line.

## Handoff / resume

Updated: 2026-12-31
Commit: fix/walls-havens-1231 @ 076e03dd16429134618cc531e6864c98478f21c1
Implemented: hedges, fences and railings of the lists above as rows in `data/overlays/layout_hand.json`, with fence lines `fix2471-havens-*` in `data/overlays/sides_hand.json`; specs `tools/place_by_hand/havens_open_sides_1231_*.json`. Four shared stretches as low garden walls in `data/props/wall_kits.json`.
Validation: the bake's own edge and side functions run in memory over the baked store, all 381 side records of the four Havens spaces compared before and after: 42 differ, all named above, no door and no opening changes, no new failure. The new test is red on the base layers (32 cases) and red without each of the 22 changed room rows. `test_havens_open_walls`, `test_havens_child_walls`, `test_specs_apply`, `test_hand_layers`, `test_hand_receipts`, `test_place_by_hand`, `test_side_compose`, `test_side_hand`, `test_side_kinds`, `test_closed_sides`, `test_town_returns`, `test_bake_inputs_contract` pass. `test_overlay_check` has one failure, the same as on the base.
Next action: a review of the two commits after 8ce8fab81d, landing gate, then a bake and a walk through the capture rooms
Blockers / unverified: not baked, no picture, landing gate not run; the review that says LAND read 8ce8fab81d

## Note 2026-12-31

The hedge list became fences and low railings on 2026-12-31 (the user: a fence, palisade or city wall; bushes may stand in front, never alone): 1624 S, 1635 N, 1640 N, 1666 S, 1683 W, 1694 S, 1716 E, 1717 N and 119419 N/S/W a low fence; 1677 W, 1760 N and 1775 W the low white railing.
