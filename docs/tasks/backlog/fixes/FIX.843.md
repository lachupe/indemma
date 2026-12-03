---
id: "FIX.843"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Cities"
---

# FIX.843 — A hand side line on a land room's face that a way from a local frame crosses is not applied (12379 N)
## Goal and scope

A sides_hand line on a land room's face is laid whatever crosses it (Fable's call C, 2026-12-03: "we never drop a hand line"; call D: a
hand-closed face with no exit of its own stands, the way crossing it is its marker). One case is left: the hand line
`mapedit470-forglanduin-north` (12379 north, kind ruin) where 119686, a room of a local frame, has a one-way south into 12379. FIX.833 pairs
that one-way with 12379's free north face (the edge 12379:north|119686:south, an opening, a ford), and the side stage lays the edge in
119686's frame (side_frames), whose storey world holds only the frame's rooms: 12379 is not there, so side_compose.hand_walled() cannot see
the hand's face, and the land's pass never composes the edge. The side report lists it ("words: shore"), not dropped, not taken.

Owned paths: bake/side_frames.py (which pass lays an edge between a frame room and a land room), bake/side_compose.py hand_walled(),
bake/side_portals.py split() (a way between two frames is two ways of one face).

Fact and owner: side.what_stands (bake/side_compose.py); exit.record (FIX.833) unchanged.

## Acceptance

- A hand line on a land room's face stands (taken or moved, side_hand.fates()) where the way crossing it comes from a local frame's room:
  the land's face is laid by the land's pass with the hand's kind, the frame's way is its marker (over_wall).
- The side report reads 12379 north taken (or moved with its reason).

## Validation

Side stage trial on the branch's edge table; tests/test_side_hand.py style rule test on a frame room's way into a land room's hand face.

## Decisions and evidence

- Found on FIX.833's real-map trial (Cities, 2026-12-03): hand lines 80 taken, 7 moved, 2 not; this one and 1619 E (no rock kind fits its
  band, listed by Fable's rule). The coordinator: "12379 N (a frame-and-land rule): file it as a follow-up ticket."
- Before FIX.833 the side was a closed pair with 12138 and the hand line was taken; FIX.833 gives 119686's one-way its record, which is right.

## Handoff / resume

Updated: 2026-12-03 (Cities)
Commit: fix/hand-frame-843 (on fix/exit-record-833)
Implemented: the cause was side_portals.one_face(): a way between a local frame and the land is laid as two faces, and the land's face
(12379:north|) lost the exit across it, so call D (side_compose.hand_walled()) saw no way crossing. one_face() keeps `exit_across`;
side_compose.hand_shut() is the one reader of a way's hand-closed faces with no exit (its own and, for a one-face way, the face across);
hand_walled() lays the land's face as the hand's wall; hand_marked() makes the frame's face (119686:south|) the wall's marker (side_pieces:
held over_wall, header over_wall {119686:south|: 12379:north|}).
Validation: tests/test_side_hand.py (the frame's way into a land room's hand face); side stage trial on FIX.833's edge table
(the f843 folder of storage scratch): T0-T10 0; hand lines 89 sides of 44 lines, 81 taken, 7 moved, 1 not (1619 E, listed by Fable's rule); 12379 north
"taken ruined_wall".
Next action: land after FIX.833.
Blockers / unverified: none.
