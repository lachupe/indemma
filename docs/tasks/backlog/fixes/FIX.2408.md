---
id: "FIX.2408"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Ost-in-Edhil worker"
track: "Bugfixing"
implementers: ["Ost-in-Edhil worker", "dc73de77-bf43-56c9-b76a-2f66ea4efb29"]
stage: "in-progress"
branch: "fix/2408-floor-reaches-jamb"
worktree: "mume3d-jamb-floor"
assignment: {"session": "dc73de77-bf43-56c9-b76a-2f66ea4efb29", "name": "Ost-in-Edhil worker", "machine": "archalpha", "worktree": "mume3d-jamb-floor", "branch": "fix/2408-floor-reaches-jamb", "started": "2026-12-30T17:47:34Z"}
verification: {"scenario": "No look from a doorway or a bank beside an opening into a built room ends on nothing between the floor, the jamb and the cut end of the wall; no rock before a framed doorway"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_cave_shell_corners tests.test_cave_joins"
deep_check: "storage/topics/edhil-1230/f2408_map.py and f2408_valid2.py over every frame, in memory"
---

# FIX.2408 — At the corners of every cave opening into a built room a strip of the floor is missing
## Goal and scope

Found 2026-12-30 while proving FIX.2401, not asked by the user. Where a cave opens into a built room, a narrow strip of the cave's
floor is missing at both ends of the opening, in the corner of the jamb: about one look in twenty straight down beside the side
(20 of 384 in the made-up rooms) falls into nothing. It is so with water and without, and the same before FIX.2401.
Outcome: the floor reaches the jamb at the corners of every opening into a built room.
Depends on: none.
Constraints: the walked way and its sill stay as they are.

Fact and owner: `cave.built_footprint` (bake/cave_shell/field.py:built_beside).

## Acceptance

- Straight looks down in the hollow beside such an opening all end on the shell, wet and dry, at every height of the built floor.
- The hollow stays closed (0 loose edges) and the opening's width does not change.

## Validation

Fast: a test in tests/test_cave_shell.py on made-up rooms at several places of the grid. Deep: the same looks at every such
opening of the map, in memory. No bake for the proof.

## Decisions and evidence

Whether the figure or the camera ever sees the strip in the game is not checked; it is a few tenths of a unit wide.

## Handoff / resume

Updated: 2026-12-30
Next action: find which part should reach the corner, the floor's rim or the sill.
Blockers / unverified: seen only in memory, not in a picture.

## Decisions and evidence

2026-12-30: the strip can be seen, in memory, no picture. With the workshops moved (MAPEDIT.1813) it lies under the water at the bank openings of 13386, mostly the north corners by 13370 and 13364: about 0.02 x 0.03 rad from the raised camera (tilt 0.25 to 1.35, 8 to 36 away), a sliver from a bank's edge, nothing for a swimmer. No built room is drawn behind it. Evidence: <storage>/topics/edhil-1230/c2-rays.md. Take these four corners as a case.

## Decisions and evidence

2026-12-30 later: the note before this one is wrong in part: what the raised camera sees by 13370 and 13364 is mostly the rock's top ending short of the built room, not this strip. Cause of the strip: joins.sill() runs a fixed SILL_LAP past the opening while the hollow's rounded corner goes farther. A second gap at the same corner: a slot between the jamb and the wall's cut end.
