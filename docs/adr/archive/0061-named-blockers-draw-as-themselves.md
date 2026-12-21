# 0061 — A blocker the words name draws as itself, never as a hill or rock face
Status: superseded by 0499
Date: 2026-11-13   Decided by: the user
Tags: sides, land, hills, readings   Tickets: FIX.475

## The user's words
> Hills should be placed where we believe hills are. Impassable thorns turning into rock should just like never happen.

## Context
The hills rule made rock out of thorns, walls and ditches around 120824, 120845 and 120846, though the readings held
"blocked.east: thorns". The user found it in 30 seconds by reading 5 rooms.

## Decision
- A blocker the words name (wall, thorns, thicket, hedge, fence, ditch, water) wins over the land and draws as itself.
- A hill or rock face goes only where the words or the area say hill, slope or cliff.
- Rooms where the land reads as a hill but the closed sides name walls or thorns are flagged as likely misreads.
- An exit is never drawn as an impassable wall.

## Why
A hill drawn where the words name a wall means the reading or the rule was wrong.

## Consequences
Refines [0053](0053-land-follows-passability.md); see [0052](0052-exits-decide-passage.md).

## Sources
The coordinator's notes, 2026-11-13.
