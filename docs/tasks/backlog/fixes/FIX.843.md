---
id: "FIX.843"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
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
Commit: none
Implemented: nothing yet
Validation: none
Next action: read side_portals.split() for an edge between a frame room and a land room; let the land's pass compose the land face of a
hand-walled way (call D) and the frame lay the way as its marker.
Blockers / unverified: lands after FIX.833 (fix/exit-record-833).

FIX.799 E4 / FIX.793 S4b (Cities worker, 2026-12-03, fix/holds-proof-799): 1618 W / 1619 E (hand line mapedit1119-havens-rocky-crag, fate
"unlaid: nothing of its family fits") is held `hand_unlaid` (side_checks.HOLD_PROOFS, its proof the hand line's own "not" fate,
side_hand.refused(); HOLD_TICKETS names this ticket) until FIX.843 seats its family; the frames' T0 "no piece" there is gone.

## Branch review 2026-12-16

Branch origin/fix/hand-frame-843 (reviewed 2026-12-16): two commits (about 50 lines + test): side_portals.one_face() keeps `exit_across`; side_compose.hand_shut() is the one reader of a way's hand-closed faces; the frame face becomes the wall's marker (Havens 1618W/1619E and 12379 north). Not on main: bake/side_pieces/side_compose.py hand_walled() has no hand_shut/hand_marked, one_face() (side_portals.py) sets no exit_across; main still holds the case as `hand_unlaid` with HOLD_TICKETS = FIX.843 (hold_proofs.py:12). Left: cherry-pick the two commits (d02e44e620 and the handoff 84bd0b8a1f), hand-resolve the moved paths (bake/side_pieces/), run test_side_hand, drop the hand_unlaid hold for 1618/1619; small. Worth landing.

## Slice 2026-12-16 (branch fix/843-hand-frame-1216, from origin/fix/hand-frame-843)

12379 north, ported onto bake/side_pieces/: the cause was side_portals.one_face(): a way between a local frame and the land is
laid as two faces, and the land's face (12379:north|) lost the exit across it, so call D (side_compose.hand_walled()) saw no
way crossing. one_face() keeps `exit_across`; side_compose.hand_shut() is the one reader of a way's hand-closed faces with no
exit (its own and, for a one-face way, the face across); hand_walled() lays the land's face as the hand's wall;
hand_marked() makes the frame's face (119686:south|) the wall's marker (side_pieces: held over_wall, count
ways_over_hand_walls). Test: tests/test_side_hand.py OverWall (the frame's way into a land room's hand face).
Kept: the `hand_unlaid` hold (bake/side_pieces/hold_proofs.py, HOLD_TICKETS) for 1618 W / 1619 E. This fix does not seat
their family (the old branch's trial still read 1619 E "not": no rock kind fits its band), so the hold still proves a real
case; it goes when that case is solved. Next: the batch bake's side report reads 12379 north taken; 1618 W / 1619 E's family.

## Closed 2026-12-17 (old bugs batch 16)

Landed on main: 001c5b2186 through land/bake1216c (merge bf5534fda9). Every release bake since answers the hand line: the
kept run 20261217-131323-world (step 11's hand_receipts.json) reads `sides_hand.json mapedit470-forglanduin-north 12379 north
side_line taken` (acceptance 1 and 2). The other case this record carried, 1618 W / 1619 E (mapedit1119-havens-rocky-crag,
`waiting: unlaid: nothing of its family fits`), was never its acceptance: it moves to FIX.1228, and the side stage's
`hand_unlaid` hold names FIX.1228 (bake/side_pieces/hold_proofs.py HOLD_TICKETS; tests/test_side_holds.py).
