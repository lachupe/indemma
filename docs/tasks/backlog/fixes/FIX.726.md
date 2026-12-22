---
id: "FIX.726"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.726 — 113239 S: its closed side is keyed on 113238's line 3 cells away (a one-way far jump), so no wall stands at the room
## Goal and scope

Found by B5 step 4 (caves/b5-shared-walls, side closers census): 113239's south side is a closed side whose edge is a one-way far jump
keyed on 113238's line, three cells away, so the side pieces stand on that line and nothing stands at 113239's own south side. Not a
height fault (B5 step 4's shared-wall rule cannot reach it): the edge key's geometry.

## Acceptance

- A closed side is keyed and laid on its own room's line; a far jump's edge does not move a closed side's wall away from the room.
- side_closers_census: 113239 S closed.

## Validation

python3 tools/side_closers_census.py on a baked world; a look at 113239.

Named checks: tests/test_side_closers_census.py asserts that a closed side is keyed and laid on its own room's line, never a far jump's edge.

## Decisions and evidence

Block B5 (docs/tasks/blocks/BLOCKS.md).

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: the room with the body has a wall on all four sides, the south wall included, with a room right below it, so the side looks closed at the room; but the ground round it carries large dark jagged shapes and orange step lines, and the pictures do not say which room is 113238 or where the far jump's line stood.

Look at: rooms 113239 and 113238: confirm the south wall stands on 113239's own line and nothing stands on the line 3 cells away; check the dark jagged ground round the rooms

Pictures:

## Capture

Capture rooms: 113239
Look from the south at the closed side.
## Closed 2026-12-17 (old-bugs batch 12): fixed, the acceptance's census proves it

- The rule is on main: bake/side_pieces/side_portals.py far_jump() and one_face(..., landing=...) (B5 step 5, 2026-11-30):
  a one-way far jump of a Portal's way in whose two faces do not meet on one line is split, and the face with no exit is a
  closed side of its own room's line. Rule test: tests/test_side_portals.py
  test_a_one_way_far_jump_lands_on_a_closed_side_of_its_own_rooms_line.
- `tools/side_closers_census.py --room 113239` on the shipped world of 2026-12-17 (manifest key 6a001b4858b6): 113239 south
  closed, "8 closing pieces of 113239:south|" (its own key, kit building rough); 113239 is in none of the census's fault
  classes.
- The 2026-12-01 verifier saw "a wall on all four sides, the south wall included" at the room; its doubt was which room
  was 113238 and the dark ground round them, not this side.
