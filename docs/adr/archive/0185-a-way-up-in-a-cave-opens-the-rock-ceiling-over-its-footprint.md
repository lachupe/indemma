# 0185 — A way up in a cave opens the rock ceiling over its footprint
Status: superseded by 0506
Date: 2026-11-30   Decided by: the user via the coordinator
Tags: caves, bake, ways   Tickets: MAPEDIT.1293, FEAT.212, B10

## The user's words
Not recorded verbatim; the coordinator's brief of 2026-11-30 gives the decision. The request that raised it, MAPEDIT.1293 (room 119147):
> the up exit has a ladder, this ladder is like totally outside of the room now. I guessthe attempt was to place it diagonaly, leading towards the next room. But the caves never opened up to accept this movement. May be this is one of the cases where the cave storey to storey connection could be applied

## Context
A way down in a cave shows a hole: the bake cuts the shell's ground and lid over its footprint (B10b). A way up stood under whole rock: its
stair or ladder ran into the ceiling, and the game pushed it inward up to 4 units off the wall to keep it in the hollow.

## Decision
- In a cave (shell) room with a way up, the bake cuts a dark opening in the rock over the way's footprint: the shell's ceiling, dark and
  lid parts, at the spot the placement rules give the way (bake/vertical_ways.py). A hidden way up stays uncut, as a hidden way down.
- The bake writes every way's spot in the shell header (`ways`); the game stands the way there and runs no placement search of its own
  for a shell room, and cuts no floor hole of its own for a way the bake has cut.

## Why
Not recorded beyond the request above; the coordinator chose it over the two options below.

## Consequences
- The opening is the way's own footprint, so a way up and a way down read alike from inside the cave.
- Refines the B10 block's one-rule fix (the bake owns the vertical way's footprint). Ways the bake does not place (a hand's place, a way over
  the ground, an off-deck way) keep the game's path.

## Alternatives considered
- Ceiling whole (the way stops at the rock): the stair runs into stone.
- A storey-to-storey shaft (the whole column between the rooms opened): costs the rock of both storeys for one stair.

## Sources
MAPEDIT.1293; docs/tasks/blocks/BLOCKS.md B10; the coordinator's brief, 2026-11-30.
