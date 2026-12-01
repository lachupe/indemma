# 0108 — The room under a bridge is drawn under its deck, at the river's level, with the water running through
Status: accepted
Date: 2026-09-26   Decided by: the user
Tags: water, layout, rooms

## The user's words
> At least the room should be there, below the bridge somehow.
> you can see the water below the bridge, at least the fact that the river is flowing in and out. And when you enter the room, you are on the same river level, just the bridge does not render full solid, so you see everything good enough.

Later the same day, of a bridge "lowered into the water": "Water one lowered, brige has to be raised by a bit."

## Context
MMapper's mappers draw the room under a bridge elsewhere, usually a storey down and two cells aside (Old Sturdy Bridge's
"Beneath the Wooden Bridge" is a stone bank a storey down and two cells west).

## Decision
- The room below is drawn in the bridge's cell, whatever its terrain (a water room, a bank or ledge at the waterline), on the
  river's level and together with the river on either side.
- From the bank or road the water visibly runs in under the deck and out the other side: the deck is open at its sides over
  one water surface.
- Standing below, the deck does not block the view (it fades or opens, as occluders do elsewhere).
- The deck stands clearly above the water; nothing of the room below (its way up, labels, people) pokes through the deck.
- The minimap keeps MMapper's own cells for these rooms.

## Why
Not recorded beyond the quote.

## Consequences
The room below is one of the stacked cases where a storey stays ([0018](0018-no-storeys-for-outdoor-heights.md)).

## Sources
The coordinator's notes, 2026-09-26; docs/decisions/current-project-decisions.md "Directions, miniatures and instances".
