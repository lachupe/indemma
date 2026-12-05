# 0258 — Shadow cascades are a graphics setting; the perf tours run 2
Status: accepted
Date: 2026-12-05   Decided by: the user
Tags: perf, rendering   Tickets: PERF.40

## The user's words
> where? In game make it a setting? For tests - sure

(answering PERF.40's finding that drawing the sun's shadow in 2 cascades instead of 4 cuts about a fifth of the
primitives on Full: a change in how near shadows look.)

## Decision
- Game > Graphics… > Shadow cascades: 2 or 4, applied at once, stored as [indemma] `shadow_cascades`. Nothing stored reads
  as 4, the look before.
- The presets set it: Laptop 2, Balanced 2, Full 4 (Full keeps its look).
- `MapLighting.lay_cascades()` is the one writer of the sun's split (facts.json row `sun.cascades`).
- The perf tours always run 2 (`tools/perf_tour.gd` TOUR_CASCADES), whatever the preset.

## Consequences
- Tour rows from 2026-12-05 on are taken with 2 cascades; rows before with 4 (Full and Balanced).
- Balanced players see slightly softer shadows near the figure; they can choose 4.
