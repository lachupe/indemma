# 0427 — Never a single archway anywhere
Status: accepted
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
the expectation of a wall that is not drawn. Caves are unchanged ([0083](0083-cave-hints-become-shape.md): the shell carves
the arch, no arch objects). Work: FIX.1241; FIX.896 is one case of it.

## Sources
FIX.1241; FIX.896; the user's request 0093f4e6a524eeb6219f54fd97c0b2bd (2026-12-17).
