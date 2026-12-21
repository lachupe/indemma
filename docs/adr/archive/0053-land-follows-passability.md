# 0053 — The land's shape follows passability: exits walkable, closed sides between different land abrupt
Status: superseded by 0499
Date: 2026-11-12   Decided by: the user
Tags: land, hills, heights, exits   Tickets: FEAT.226

## The user's words
> YES

(the user's answer to the hills rule, plus their addition: never break what the room descriptions, the area logic and the
terrain maps describe, in that order.)

## Context
In the game, low slopes between different land read as walkable where the map says closed.

## Decision
1. An exit is walkable: a gentle slope or steps, as the words describe the climb.
2. A closed side between different land (hill against plain, ridge against valley, by the words) is an abrupt face at that
   side: cliff, bank, scarp or drop, high enough to read impassable on its own, even on a small hill.
3. Inside one body of connected rooms the land stays smooth.
4. Added-up rise steps (+1.5 / ++4) are a minor input that says roughly where land is higher; they never decide edges.
5. Precedence: room words, then area logic, then terrain maps (last).
6. The same hill on both sides: same level, the side follows the words (both say hedge: a hedgerow).
7. Death-trap drops are deep; canyons need not be deep otherwise.

## Why
A closed side must read as "cannot go there"; height smeared over rooms reads as a walkable slope.

## Consequences
Acceptance of hills work: every closed side between different land reads as a barrier, every exit as a way through.
Blockers named in the words win over this ([0061](0061-named-blockers-draw-as-themselves.md)).

## Sources
The coordinator's notes, 2026-11-10 and 2026-11-12.
