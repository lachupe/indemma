# 0005 — Pandora's z is only an order between rooms; heights come from heightmaps and descriptions
Status: accepted
Date: 2026-10-02   Decided by: the user
Tags: heights, pandora, land

## The user's words
> Use pandoras maps height more as general layout. Height should depend on elevation calculated by heightmaps, room descriptions and pandoras Z difference is a mere (higher than previous).

## Context
Pandora's layout was being applied to mountain areas; its z values looked like heights.

## Decision
Pandora gives the layout. Its z only says that one room is higher than another; it is never a height or the size of a
rise. Heights come from the heightmap and the room descriptions (the relief reading).

## Why
Not recorded beyond the quote.

## Consequences
Height work reads the heightmap and the readings; the hills rule later ranks words over area logic over terrain maps
([0053](archive/0053-land-follows-passability.md)).

## Sources
The coordinator's notes, 2026-10-02.
