# 0427 — Never a single archway anywhere
Status: superseded by 0493
Date: 2026-12-17   Decided by: the user
Tags: doors, openings, entrances   Tickets: FIX.1241

## Evidence
The user, 2026-12-17 21:07, in play at 5621 Dark Hallway (request 0093f4e6a524eeb6219f54fd97c0b2bd, picture: a lone archway
frame standing free in the vaulted hall, on no wall):
> I am astonished how lively this stupid archways are. Just put a rule, hard rule. Never put a single archway anywhere. Never

## Context
ADR 0038 draws an archway wherever the words name one and adds a wall either side when it would stand alone. Lone frames
keep appearing anyway (5621; FIX.896 at Bree 117667 north): the arch piece is placed, the wall that should hold it is not.

## Decision
- An archway (any arch or doorway frame piece) is drawn only inside a wall that stands on both its sides, in the same
  room and on the same side line.
- Where no wall stands on both sides when the room is drawn (none laid, none added under 0038, a side left open), no arch
  piece is placed: the opening stays an opening.
- A hard rule over every room and kit: a test over the drawn world fails on any arch piece without wall on both sides.

## Why
The user: lone archways keep appearing; a hard rule instead of case-by-case fixes.

## Consequences
Revises [0038](0038-archway-whenever-named.md) in part: its added wall still holds an arch, but an arch is never placed on
the expectation of a wall that is not drawn. Caves are unchanged ([0083](../0083-cave-hints-become-shape.md): the shell carves
the arch, no arch objects). Work: FIX.1241; FIX.896 is one case of it.

## Addition 2026-12-18
The user, 2026-12-18 (relayed verbatim):
> Yeah, but thats archway with a wall, not without it. And we had like 20 tickets about this problem, it is still not solved. So I hope new house kit will aid in this regard

- An archway comes with its wall, never without it: where the words name one, it is an arch set in the wall of that side
  (a wall piece carrying the arch), never a frame on its own.
- Both sides: a way's arch or doorway frame stands only with wall course on both sides of its gap
  (side_frame.frame_stands()); the client's arch only in a kit wall's gap or the room's own wall (room_arches.gd).
- No exceptions: the ring of arches (arch_ring) and the free arch models of the hand gems are removed; an arch model in a
  gem stands only on its curtain line.
- The arch-in-wall piece: the house kit (FEAT.633, then FEAT.652) when it reaches the game; until then the existing kits'
  doorway walls (wallkits/<kit>/gate, dungeonkit/gate, cavekit/gate, elven/gate-open).

## Answers 2026-12-18

- A side with no way out (Q2, the user, 2026-12-18): "Blind arch in wall (Recommended)", the option reading "Today's kit
  gate piece set in the wall with its opening filled by wall: an arch shape in the wall, nothing to walk through. One rule
  for every such side; the house kit's piece replaces it later." A reading archway on such a side is kept as
  `archway@side`; the edge bake gives the closed side the kit's gate piece (bake/edges/kit_face.py blind()) and the side
  stage lays it at the side's middle with a wall module across its gap (bake/side_pieces/side_kits.py blind_of()).
- 5621 Dark Hallway's "a low arch at its end" (Q1, decided by the Stabilize session under the project rule "decide from
  the reading and record why"): south, over the way to 5622, in that side's wall. Why: 5622 is the hall's collapsed end,
  MAPEDIT.1182 puts the archway's ruin south, and an arch over a way out in its wall is allowed. Recorded as hand data
  (data/overlays/readings.json, 5621 and 5622 `archway@south`), not as a case in code.

## Sources
FIX.1241; FIX.896; the user's request 0093f4e6a524eeb6219f54fd97c0b2bd (2026-12-17).
