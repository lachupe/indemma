# 0139 — Finish order: the five topics' features first, then bugs with their mapedits, mapedits last
Status: accepted
Date: 2026-11-25   Decided by: the user via the coordinator
Tags: process, landing

## The user's words
> Not recorded. The coordinator's notes of 2026-11-25 carry it as "User order (11-25): features of the five topics first (houses+outer walls, settlements+miniature walls, caves, world scale; flicker = bugs), then bugs with their connected mapedits, mapedits last."

## Context
Open work had grown into features, bugs and a queue of the user's map-edit requests, all competing for the bake. Fixing
single map spots before the features that redraw those places made them be redone after each feature landed.

## Decision
Work is finished in this order:
1. Features of the five topics: houses with their outer walls, settlements with miniature walls, caves, world scale (the
   flicker work counts as bugs, not as a topic).
2. Then bugs, each together with the map edits connected to it.
3. Map edits last (the MAPEDIT queue of the user's requests).
One topic at a time, per [0140](archive/0140-one-builder-batched-bakes.md).

## Why
Not recorded. The ordering follows from the aim: a map edit or bug fix on a place that a topic still redraws is wasted.

## Consequences
Map-edit requests stay queued, never lost; the order governs what is picked next, not what is recorded.

## Sources
The coordinator's notes, 2026-11-25.
