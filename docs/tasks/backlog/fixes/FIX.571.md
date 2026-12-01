---
id: "FIX.571"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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

## Map edits of this class (intake 2026-11-20, linked 2026-11-21)

MAPEDIT.1135: flickering. Fixing the class should close them; check each room when this lands.
