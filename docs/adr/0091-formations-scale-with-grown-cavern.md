# 0091 — A grown cavern keeps its formation density: the count scales with its area, each piece at normal size
Status: accepted
Date: 2026-11-24   Decided by: the user
Tags: caves, scale, props   Tickets: FEAT.212

## The user's words
> Looks good to me, I would only add a sort of multiplier for the  stalactites / stalagmites. If there are a few, few would be normally 2-3 then its scale 1/factor * the normal number
> Something like that.

## Context
Cavernous Crossing (112300) and the Vast Cavern (117968) were grown to 2x2 and 3x3 cells (tools/cavern_space.py). With the old count, a grown room looked emptier than a normal one.

## Decision
When a cavern is grown, every formation count from its words ("a few" = 2-3) is multiplied by the room's area in cells (2x2 gives x4). Each formation stays its normal size.

## Why
A bigger cavern should look as busy as the words say, not sparse.

## Consequences
Refines [0089](archive/0089-bigger-rooms-before-play-scale.md): bigger rooms carry proportionally more dressing, never larger pieces.

## Sources
The coordinator's notes, 2026-11-24; branch feat/cavern-grow.
