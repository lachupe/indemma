# 0142 — A fall death-trap room is not drawn: a cleft in the land and a skull post at the lip
Status: superseded by 0492
Date: 2026-11-25   Decided by: the user via the coordinator
Tags: deathtraps, caves, rooms, land   Tickets: FEAT.212

## The user's words
> Not recorded. The coordinator's notes of 2026-11-25 carry it as "Fall death-trap rooms (DEATHTRAP + is_fall) are undrawn: the cleft on the land, skull post at the lip; non-DT high-damage falls (Ost-in-Edhil) stay real places."

## Context
Under the cave shell (FEAT.212 step 2) a death-trap fall room cannot be a cavern floor: nobody stands there. [0081](0081-deathtrap-hard-override.md)
already made a fall a drop with no plate or road and kept the skull post.

## Decision
- A room that is a death trap and a fall (`DEATHTRAP` with `is_fall`) is not drawn as a room. The land shows the cleft
  and a skull post stands at its lip.
- A fall that is not a death trap, however high its damage (Ost-in-Edhil), stays a real, drawn place.
- Other death traps follow 0081.

## Why
Not recorded. Death means nobody can be in the room, so there is nothing to draw (as 0013 had it before 0081).

## Consequences
Refines 0081 (the room itself is dropped, not drawn as a pit). A test covers it with Ost-in-Edhil as the counter case; the
list of non-DT falls goes to the user.

## Sources
The coordinator's notes, 2026-11-25; FEAT.212.
