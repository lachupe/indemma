# 0050 — Bake order: carve water first, shape entrance land on final terrain, lay pieces last
Status: accepted
Date: 2026-11-12   Decided by: the user
Tags: bake, water, entrances, sides

## The user's words
> Maybe entrances should be placed after terrain and water are done? Or at least re-checked?

> Water carves should happen pretty much as one of the first things.

On side stones floating over water: "for sure can happen after water. This is sort of props."

## Context
Later passes (river beds, the last planes step) lowered land under cave mouths and side stones already laid: buried and
broken mouths, stones floating over the water at 11152.

## Decision
Fix such faults by stage order, not by guards:
1. water carving runs early;
2. land-shaping sides (a land body owning its border, face cuts, banks, raised-room rock) are applied with terrain and water;
3. entrance land (mouth_land) is shaped once terrain and water are final;
4. side pieces (stones, courses, hedges, walls, gates), props and stones are placed on the final land;
5. a final check on the final land proves nothing moved.
Land-shaping sides may meet the water's edge but never fill, narrow or lift a channel or bed; a check proves the bed after
the sides equals the bed after carving.

## Why
A later stage that moves land breaks whatever an earlier stage placed on it.

## Consequences
One rule for stage and verify: an exception a stage gains is read by the release verify through the same function (AGENTS.md).

## Sources
The coordinator's notes, 2026-11-12.
