# 0609 — Effects whose start was seen also stand as timed rows in the lower right column
Status: accepted
Date: 2026-12-30   Decided by: the user (the rows, the timer, the tooltip); the session "Hardening" (the details marked below)
Tags: hud, ui   Tickets: FEAT.908

## The user's words
> About the notification bar. For the notifications and things that stick as effect, we probably can add them as notifications and keep
> in the right lower corner, with the visible timer ticking up vs expected time. Tooltip - name, more timings explanations, including
> community timing values.

## Decision
- An effect on the player stands as a row in the lower right column: its icon at the edge, left of it the time since its last start or
  renewal against its usual time ("2:10 / 26:00"). The usual time is the character's own measured average, else the community's.
  With neither, only the time since it began.
- The tooltip has the name, what it is, the community's usual time, the character's own average, how long it is on and what is left.
- Details, the session's: the row under the portrait stays as it is (ADR 0191), since the user has not said to remove it; an effect
  whose start was not seen has no row, for it has no time to tell; troubles keep the foot of the column and good effects stand over
  them; the sooner one ends the nearer the foot;
  short of room the good effects give way, the one with most time left first, and a trouble never folds for one.

## Consequences
Revises ADR 0191 in part: good effects are no longer only under the portrait.
