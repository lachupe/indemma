---
id: "FIX.565"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "b1114585f423 2026-12-04"
stage: "user"
stage_note: "verified by shots 2026-12-07: both places are clear"
---

# FIX.565 — Empty cells inside a town space drawn as closed box houses (Tharbad 11545 west, 11602 east)
## Goal and scope

A cell left empty inside a town space's frame (between its rooms) is drawn as a closed box house (SpaceNesting.holes(), FIX.540's note). The user does not want them: MAPEDIT.825 ("remove this fake house west" of The Old Tower Street 11545; after the hand widened the room over the cell, the verifier still saw "the grey walled box still stands (roof gone, walls left)") and MAPEDIT.921 ("this room has to be normal size room, also without a fake building to the east" at Outside the South Gate 11602). Hand data cannot remove them: a room stretched over the cells is what the user rejects in 921.

## Acceptance

- An empty cell inside a town frame is drawn as open ground (the street's or the town's floor), not as a closed building, unless a hand or a reading says a building stands there.
- MAPEDIT.825 and 921 show no box house beside their rooms.

## Validation

A preview bake of Tharbad (tools/preview_bake.sh) with captures of 11545 west and 11602 east; quick gate.

## Decisions and evidence

Filed 2026-11-19 by the pack-1119 helper C (laptop) from MAPEDIT.825 and 921; no existing FIX found (task_index find: fake house, holes, SpaceNesting).

## Handoff / resume

Updated: 2026-11-19 (filed by pack-1119 helper C)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing
Validation: none
Next action: find where the town frame's empty cells get their closed house (SpaceNesting.holes()) and stop it for a cell a hand cleared
Blockers / unverified: none

### Slice lane5a (2026-12-03, branch fix/lane5a-towns)

Cause (the class, not Tharbad): `SpaceNesting.holes()` had two rules. In the world a cell counted only where the room that
left it was drawn in another frame (ADR 0187, FIX.732); in a space's frame EVERY claimed room's MMapper cell counted,
so a room a hand moved within the town (The Old Tower Street 11545: MMapper (209,-188), drawn (211,-188)) or a
miniature realised into it left a closed box house at its old cell. Fix: one rule for every frame,
`SpaceNesting.left_for_another_frame()` (the owner; registry row `frame.vacated_cell`): a cell is a hole only where its
room was taken into a frame of its own (an instance, whose building the box stands for); anywhere the frame itself
draws the room elsewhere, its old cell is the frame's ground. On the 2026-11-25 map the frames' holes fall to 6, each
left by a room of another frame (Tharbad keeps (217,-191), The Illusionist's Laboratory's instance); 11545 west and
11602 east have none. Tests: `tests/moved_room_no_trace_smoke.gd` `check_town_space()` (a town space: a street moved
within it leaves no box, a nested instance keeps its building); `tests/local_spaces_smoke.gd` (every hole of every
frame is a cell a room drawn in another frame left; every closed building the window stands is on a hole). The pinned
checks that the Pony's Game Room leaves a box in Bree went: the Game Room is realised in Bree's frame, so by the same
rule its old cell is Bree's ground. No bake (client only). Left: pictures of 11545 west and 11602 east.

## Verification 2026-12-07: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.565/2026-12-07-11545-play-west.png
- <keep>/finds/after-pictures/FIX.565/2026-12-07-11545-play-east.png
- <keep>/finds/after-pictures/FIX.565/2026-12-07-11545-side-west.png
- <keep>/finds/after-pictures/FIX.565/2026-12-07-11545-side-east.png
- <keep>/finds/after-pictures/FIX.565/2026-12-07-11545-overview.png
- <keep>/finds/after-pictures/FIX.565/2026-12-07-11545-close.png
- <keep>/finds/after-pictures/FIX.565/2026-12-07-11602-play-west.png
- <keep>/finds/after-pictures/FIX.565/2026-12-07-11602-play-east.png
- <keep>/finds/after-pictures/FIX.565/2026-12-07-11602-side-west.png
- <keep>/finds/after-pictures/FIX.565/2026-12-07-11602-side-east.png
- <keep>/finds/after-pictures/FIX.565/2026-12-07-11602-overview.png
- <keep>/finds/after-pictures/FIX.565/2026-12-07-11602-close.png
