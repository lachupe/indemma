---
id: "FIX.571"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/lane7-props-drawing"
---

# FIX.571 — Props flush with the floor fight it: flower beds, fountain and pool, door leaf sills, chessboard squares (the rooms round 105219, MAPEDIT.860)
## Goal and scope

The user, 2026-11-20, accepting MAPEDIT.860 (White Platform with a Pavilion 105219, Rivendell): "All rooms around flicker actually".
Found by FIX.525 (the bridges' flicker): its probe `tools/deck_surfaces_probe.gd --rooms=105219` (faces turned up within 0.03 of another
face over the same point, every mesh of the views within 16 units) lists no bridge there; what fights is props whose flat faces lie
flush with the room's floor (Ground/TerrainSurface at y 0): the flower beds' ground patches (Props/flowers..flowers5, about 1,700 faces
over the rooms round it), the fountain's and the pool's bases (95 and 24 faces), the door leaf pairs' sills (DoorLeafPair, 80), and the
chessboard's squares on its board (64). Two faces at one height fight in the depth buffer: patches that move with the camera.

The same class as FIX.525 (a deck has one walking surface), on the floor: one owner of the floor's top; a prop's piece that lies on the
floor stands a fixed clearance over it (or under it, hidden), never at its height. Remove it at the source (the prop builders or the
one place props are stood on the floor), with a rule test over every prop kind, as tests/deck_one_walk_smoke.gd does for the decks.

## Acceptance

- No prop's face turned up lies within a fixed clearance (ObjectBridges.WALK_CLEAR, 0.02, or its own) of the floor it stands on, or of
  another face of the same prop over the same point (the chessboard's squares and board).
- A rule test over every prop kind built as the game builds it; ratchet at 0.
- MAPEDIT.860's rooms checked again with two camera angles.

## Validation

The rule test; quick_gate; a capture of 105219 and the rooms round it from two angles.

## Decisions and evidence

Probe output: `../storage/fix525/105219-fights.txt` (2026-11-20, main 37ac64b8d plus FIX.525's branch).

## Handoff / resume

Updated: 2026-11-20
Commit: none
Implemented: nothing (filed by FIX.525)
Validation: none
Next action: find where the flower beds' ground patches are built and at what height, then the rule
Blockers / unverified: whether these faces are what the user sees flickering (the probe finds coplanar faces, it cannot see)

Slice 1 (Lane 7 props drawing, 2026-12-04, fix/lane7-props-drawing): one owner of a prop piece's clearance over its floor,
FloorClear.lift() (src/runtime/rooms/floor_clear.gd): the least rise that leaves no face turned up of the piece within
ObjectBridges.WALK_CLEAR (+0.002) of the holder's y 0, applied by MapProps.place() to every piece it stands (pack model, town piece,
built shape; heights of a mesh's up faces kept on the mesh). The chessboard's squares, the rug's field and the built (frozen) pool's
water stand the clearance over their board, border and shore. Rule test tests/prop_floor_clear_smoke.gd: 1171 props (every kind x
look x `any` model) built through place(): 0 faces on the floor (ratchet 0); two pieces of one prop face to face (parallel, of
another look) still in 14 built shapes (barn, house, stable boards, butcher_block, fish_rack, vat, tool_rack, hearth, hanging rope):
ratchet BETWEEN_MOST 14, falling. Facts row prop_piece.floor_clear. Not done: those 14 builders; the two-angle look at 105219 and
the rooms round it (MAPEDIT.860, MAPEDIT.1135); the cover's own flowers (cover_clutter, not props) unread.


## Map edits of this class (intake 2026-11-20, linked 2026-11-21)

MAPEDIT.1135: flickering. Fixing the class should close them; check each room when this lands.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 105219.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: b5d85a693a props clear the floor; tests/prop_floor_clear_smoke.gd ratchet 0; 14 builders left
