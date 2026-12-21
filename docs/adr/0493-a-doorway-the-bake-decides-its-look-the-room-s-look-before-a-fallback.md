# 0493 — A doorway: the bake decides its look, the room's look before a fallback kit, and no arch without a wall on both sides
Status: accepted
Date: 2026-12-21; decisions of 2026-11-08 to 2026-12-18   Decided by: the user (0038, 0042, 0079, 0427); the bug hunt's coordinator, the user away (0303)
Tags: doors, openings, entrances, bake, edges   Tickets: FEAT.144, FEAT.324, FEAT.633, FEAT.652, FIX.443, FIX.448, FIX.896, FIX.1241

Note: Accepted (merges accepted decisions; no new decision).

## Evidence
- "Bake should decide how the door looks ... Game and runtime decide the STATE of the door. open, closed, locked, bashed, broken whatever"
  (2026-11-09)
- "Never put a single archway anywhere. Never" (2026-12-17); "Yeah, but thats archway with a wall, not without it." (2026-12-18)

## Context
Client code chose leaves from room words, fallback kits overrode a room's own look, and lone arch frames kept appearing.

## Decision
**Who decides**
- The bake decides a door's kind, frame, material and size and stores them in its entrance record. The client builds the recorded leaf and
  changes only its state (open, closed, locked, bashed, broken). `tests/test_no_client_door_look.py` forbids door-look deciders in client
  code. (from 0042)

**Which look** (from 0303 unless marked)
1. The door's own word comes first: a curtain is cloth whatever the wall.
2. Then what the room's words or look say. The look's own gate is asked before a kit's leaf.
3. A kit's leaf or arch is only the fallback. Where one face states a look and the other wears a kit only as a fallback, the look's gate
   frames the door. A kit a room states keeps its arch.
4. With one owner of the side's wall, that owner's kit alone is asked for the arch. Where the owner wears it only as a fallback and the face
   across keeps a stated look, that look's gate frames the door.
- In built rooms the words (curtain, slab, bars) choose the opening. Timber walls get timber doors. (from 0038)

**Leaves** (from 0079)
- All leaves swing outward. A plank door sits on the wall face over the frame.
- Building doors are drawn shut in pictures and models and cut into real leaves in Blender (`tools/blender/door_leaves.py`). Doors must work
  in the game.

**Arches** (from 0427 unless marked)
- A way whose words name an archway gets one, set in the wall of that side; where it would stand alone a wall is added either side. (from
  0038)
- Any arch or doorway frame piece stands only inside a wall drawn on both sides of its gap, in the same room and on the same side line.
  Where no such wall is drawn, no arch is placed and the opening stays an opening.
- No exceptions in any room or kit: no ring of arches, no free arch models. An arch model in a gem stands only on its curtain line. A test
  over the drawn world fails on any arch without wall on both sides.
- An archway named on a side with no way out is a blind arch: the kit's gate piece set in the wall, its opening filled by wall.
- The arch-in-wall piece is the house kit's (FEAT.633, then FEAT.652) once it reaches the game; until then the existing kits' gate pieces.
- 5621 Dark Hallway's "low arch at its end" stands south, over the way to 5622, as hand data (readings.json, 5621 and 5622 `archway@south`).
- In caves the shell carves the arch and places no arch object (ADR 0083).

## Why
The bake decides once. A room's own statement is evidence about that door and a fallback kit is the lack of any. (from 0303) Empty
doorways made generated houses split. (from 0079)

## Consequences
- A leaf must fit its opening, so the look wins the doorway as well as the leaf. (from 0303)
- Secret doors: ADR 0504. Which sides have a door: ADR 0396.

## Replaces
- 0038: carried. Dropped: placing an arch on the expectation of a wall that is not drawn (replaced by 0427).
- 0042, 0079: carried whole.
- 0303: carried. Dropped: the estimate of about 75 changed doors.
- 0427: carried with its additions and answers of 2026-12-18. Dropped: request ids and function names of the first implementation.

## Sources
The tickets above; bake/edges/kit_face.py, bake/side_pieces/side_frame.py `frame_stands()`, src/runtime/rooms/room_arches.gd; fact rows
`door.look`, `door.model`, `door.size`, `way.gate_piece`.
