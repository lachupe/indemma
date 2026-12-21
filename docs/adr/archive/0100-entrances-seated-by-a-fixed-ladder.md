# 0100 — Every way in is seated by a fixed ladder: the neighbour's hill or cliff, else raised ground, last a small rock
Status: superseded by 0494
Date: 2026-11-15   Decided by: the user
Tags: entrances, instances, land, bake   Tickets: FIX.539

## The user's words
> There is no excuse

(for a missing or unseated entrance where the neighbouring room has a hill, mountain or cliff.)

## Context
The warning list of the bake's entrance step (`tools/entrance_report.py`) was the same set of places the user kept filing
tickets about, and the bake passed silently where seating was easily possible.

## Decision
1. A hill, mountain or cliff in the neighbouring room: set the entrance into it. An existing high face is the mouth's back
   wall, not a tear.
2. An entrance on water or in an open flat room: raise the ground, add a hill or a cliff.
3. Worst case only: a small boulder or rock with a very small black opening, tinier and better looking than the first
   fallback rock.
- Never ship "nothing drawn" on land. When the land stage refuses a seat (`unlaid`), check the neighbour's land first.
- The entrance report's warning list must go to zero.
- Squeeze-in (FIX.539): a building with no free land beyond its room's side takes one third of the parent room, the room
  keeps two thirds; the piece is smaller, its back at the room's edge, and may reach a bit outside where the neighbour's
  land is free. A place entered from two rooms may stand on their border, with a model that shows both entrances.

## Why
The user was most surprised that entrances were left out where seating them was easily possible.

## Consequences
Refines [0043](0043-cave-mouth-faces-its-exit.md) and [0046](0046-instances-are-first-class.md). The entrance's size
follows [0101](0101-modest-entrance-enough-land.md); the seat checks follow [0132](0132-mouth-seat-limits-hard-choice-graded.md).

## Sources
The coordinator's notes, 2026-11-15; FIX.539; tools/entrance_report.py.
