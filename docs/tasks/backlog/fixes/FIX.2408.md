---
id: "FIX.2408"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Ost-in-Edhil worker"
track: "Bugfixing"
verification: {"scenario": "No look from a doorway or a bank beside an opening into a built room ends on nothing between the floor, the jamb and the cut end of the wall; no rock before a framed doorway"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_cave_shell_corners tests.test_cave_joins"
deep_check: "storage/topics/edhil-1230/f2408_final.py, f2408_origin.py and f2408_hash.py over every frame, f2408_banks2.py at the banks, in memory"
review: {"reviewer": "edhil_jamb_review", "model": "Codex GPT-6.3 high", "day": "2026-12-30", "sha": "32a19dc412d6", "verdict": "land", "check": ["test_cave_shell_corners.py", "test_cave_joins.py"], "source": "storage/topics/edhil-1230/2408-independent.md and board 43c07da1dacf", "topic": {}, "recorded_by": "01a2c13c-3375-7841-aaf7-c541898cc20f"}
implementers: ["Ost-in-Edhil worker", "dc73de77-bf43-56c9-b76a-2f66ea4efb29", "mume-e7"]
stage: "handed-over"
branch: "mapedit/edhil-workshops@5a45d561bf"
worktree: "mume3d-jamb-floor"
stage_note: "Lands only inside the joined branch mapedit/edhil-workshops with MAPEDIT.1813, FIX.2401, FIX.2408 and FIX.2412, in the next normal package. Reviewed: land. Gate passed, handover_check ok. The look in the game after the bake is still open."
assignment: {"session": "dc73de77-bf43-56c9-b76a-2f66ea4efb29", "name": "Ost-in-Edhil worker", "machine": "archalpha", "worktree": "mume3d-jamb-floor", "branch": "mapedit/edhil-workshops@5a45d561bf", "started": "2026-12-30T21:45:29Z"}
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

## Note 2026-12-30

2026-12-30, tip ff2a648951fc (two commits on c6b9c7c42a). Two causes at one contact. (1) joins.sill() ran a fixed 0.4 past the opening; the hollow's rounded corner goes farther, so the floor ended short of the jamb: corner_ends() now runs the sill as far as the hollow goes behind the jamb. (2) The jamb and the cut end of the wall met only in plan, so a look along the side went between them: an upright face (joins.cheek(), mesh.cheeks()) stands there now. Opening width, sill inside the opening, routes and dry roofs unchanged. The drawn floor edge is settled: room_floor.gd ends a whole-cell room's floor on its rectangle, 0.06 past it off the cell grid; no kit wall stands at such a side, the jamb is the shell's own. Whole map in memory, old and new: 807 storeys, 418 openings; 92 storeys in 60 frames change; triangles gone 0, holes 0/0, folds 1/1, +1.6% triangles, none inside the hollow. Looks from a doorway ending on nothing: 3043 to 373 of 25078 at the tip; with eyes held over the cave's ground and under its roof 3790 to 258 of 33429 (measured at the first commit 0eb78f6dbb; the second only draws the face back 0.05 at framed doorways), no storey worse. Left: 254 of the 258 fall into the groove between a hall's floor edge and its broken jamb set back up to about 0.6, 4 single ones are not explained. Both old. Tests: tests/test_cave_shell_corners.py (red on the old code) and all 37 cave modules pass. The rock's top ending short is FIX.2425. Not done: gate, bake, a look in the game.

## Note 2026-12-30

2026-12-30, tip 2fcf2b3646d7, replaces the note on ff2a648951fc. That version was held in review, rightly: its slanted looks were not the ticket's straight-down ones, and its label groove for the leftovers was wrong. Now: (1) the floor behind the jamb is a piece of its own at each corner (joins.corners()), the walked sill unchanged, a shaft shortens that corner alone; (2) the wall is carried from its own cut columns to the jamb (mesh.turned_to_jamb()), no search distance; (3) beside a bank jamb and lip never stand proud, what did was sliced open (the real banks 13370 and 13364 have framed flat jambs, so nothing changes there). In memory over the 418 openings the builder makes, old/new: straight down dry 29747/3755 of 226579, wet 480/40 of 5443; all that remain are behind the drawn rock or, seen from a hall lying lower, only from under the ground. Slanted looks from the halls 1323/23 of 48379, none new: 18 are FIX.2440, 4 look down the way down of 11686, 1 is at FIX.2407's place. No opening narrower in 10032 width looks. Byte for byte against c6b9c7c42a: 715 of 807 storeys identical, 92 in 60 frames change in floor, walls and walls_high alone, holes 0/0, folds 3/3, triangles +0.3%. Bake: wakes 7k alone (about 270 s), then what reads cave_shell.bin (7ky, 8y, manifest); outputs that must stay equal: every other file, and the 715 storeys. 38 test modules, 570 tests, pass at the tip. Not done: gate, bake, a look in the game.

## 2026-12-30, 32a19dc412

Of the 3795 looks straight down that meet no floor, 3286 start behind the drawn rock, 60 behind a front face, 449 seemed reachable: the drawn wall stands up to 0.5 inside the field's zero, so their far point was behind it too. A flood in three dimensions seals off 442 of the 509; 67 join by a long way round, 18 of them (34407) under the foot of the wall strip carried to the jamb. That was a fault of this fix: at 824 of 825 strips the foot hung over the floor, up to 0.30. It now stands SINK under it: 0 of 825. FIX.2443 holds the lip's head found on the way. Evidence: storage/topics/edhil-1230/f2408_origin.py, f2408_flood.py, f2408_foot_all.py, f2408_tests_dcb3/.

## Correction, 2026-12-30 22:05

The note above says 18 origins at 34407 were joined under the strip's foot. That was one way; with the foot sunk they are still joined, by a second one over the lip that the code before this fix has too (FIX.2443). At 34407, 11693 and 98606 every old face is still drawn and the tip only adds faces, so it opens no way that was not open before. Banks 13370 and 13364 on the tip with the workshops' new layout: 0 lost of 16000 looks. Evidence: storage/topics/edhil-1230/f2408_residual.py, f2408_banks3_*.txt, f2408_flood_sunk.txt.

## Independent review 2026-12-30 · 32a19dc412d6 · edhil_jamb_review

- reviewer: edhil_jamb_review
- model: Codex GPT-6.3 high
- day: 2026-12-30
- sha: 32a19dc412d6
- verdict: land
- check: test_cave_shell_corners.py, test_cave_joins.py
- source: storage/topics/edhil-1230/2408-independent.md and board 43c07da1dacf
- recorded_by: 01a2c13c-3375-7841-aaf7-c541898cc20f
