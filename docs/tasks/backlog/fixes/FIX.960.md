---
id: "FIX.960"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "38313d4a5dc6 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10, test-only: python3 tools/verify_tickets.py prove FIX.960 (no pictures)"
prove_by: "door_ways_down_smoke,front_stairs_smoke,test_front_stairs.py"
---

# FIX.960 — 13065 Below a Crumbling Tower: its way down to 13066 is planned off the land (door_ways_down red on main)
## Goal and scope

tests/door_ways_down_smoke.gd is red on main (bf5207880 and later): "13065's way down (slope), under the land, is marked for the land's hole". 13065 Below a Crumbling Tower's way down to 13066 Dunland Trail is planned as a flat path at height 0 with land false, drawn by 13065, while 13066's end plans the ladder up the land face (land true, drawn by 13066): two plans for one pair. The path lies under the land.

## Acceptance

- One plan for the pair 13065/13066, the same from either end (GroundWays.plan(): "The same for either end"), on the land.
- door_ways_down_smoke passes on a fresh bake.
- The cause removed for every room it moved, not this pair alone.

## Validation

A probe of the pair's frames and plans (frame_of, land_holds, GroundWays.plan both ways); door_ways_down_smoke after the bake; quick_gate.

## Decisions and evidence

- Release keep 20261205-215542: 13065 down a ladder, land true, builder 13066, no keep_spot. Release keep 20261206-053655: a slope/path, land false, builder 13065, keep_spot true (WayRules.into_hand_space(): 13065 and 13066 in different frames). found.json's space:crumbling-tower-1119 (rooms [13663], front 13065 up) is the same in both.
- Cause (probe on main, 2026-12-06): neither suspect. GroundWays.plan() on the laid map gives one ladder from either end, both rooms in the world frame. The bad record is the front stairs': FrontStairs.room_records() wrote every way of a space's front room (13065 is space:crumbling-tower-1119's front room), placed by the edge step with no land, and bake_ways took the room's records whole. Hidden until a7dfd84097 (before it the edge step wrote front_stairs.json with no room).
- Fix: the file holds only the asked ways (asked_of()); bake_ways and RoomLayout.placed_ways() take every other way from the rules. Fact way.front_stair reworded.

## Handoff / resume

Updated: 2026-12-06 (Blue Mountains)
Commit: 9eba56c33c
Implemented: the front stairs hold only the way into the space; a front room's other ways are the rules' on the land
Validation: tests/test_front_stairs.py, test_fact_owners pass; front_stairs_smoke (its new rule checks) and quick_gate wait for a Godot slot after nb1206p's gates; door_ways_down_smoke and front_stairs_smoke's file check need the bake (NEEDS BAKE: edges, ways)
Next action: quick_gate, then PLEASE LAND with the next bake package
Blockers / unverified: no Godot run yet

### Landed (2026-12-09, Blue Mountains)

Landed in package nb1206r (release bake 2e670dae9e, 2026-12-06): fix/ruin-way-13065 @ 2fc3f46c34. Proved on main 0053671c19 over the world of 2026-12-09: door_ways_down_smoke's check that each way down under the land is marked for the land's hole passes, 13065 included. The run's one red is 12926's hidden way down still showing a piece before it is found (the secrets change ac44eca896 of 2026-12-09, not this ticket).
Next action: shots and the picture verifier.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (38313d4a5d 2026-12-09 FIX.954 and FIX.960: landed in nb1206r, proved on today's world); not re-verified by picture.
