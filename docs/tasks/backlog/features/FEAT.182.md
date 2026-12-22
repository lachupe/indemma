---
id: "FEAT.182"
kind: "feature"
status: "superseded"
priority: "P3"
area: "bake/speed"
renamed_from: []
owner: "unassigned"
superseded_by: "BAKE.108"
closed: "2026-12-21"
---

# FEAT.182 — Planes tiles in parity order: a 4-deep chain instead of 23 (changes the land once)

## Goal and scope

The planes stage solves 64 tiles in row order; each tile reads the land its earlier king's-move neighbours committed, so
the dependency chain is 23 tiles deep and at most 5 wide (storage/bake-speed-2026-11-01/F-DESIGN.md, FEAT.133 step F).
The chain, not the scheduler, bounds the stage: 44.7 s of 110 s CPU on a free machine, more under load.

Solving the tiles by parity class ((col mod 2, row mod 2), then tile order) makes the chain 4 deep: the critical path
drops to about 13.8 s on the same durations, about 31 s saved per planes stage on a free machine and about 60 s under
load, in both stages.

## The decision this needs

Every tile then sees different neighbours' land, so the baked land changes once (a deliberate output change, reviewed
like any land change: verify, the map tier, captures of a few tile seams). After that the output stays byte-identical
for any number of jobs, as today. The user decides whether the gain is worth one land change.

## Acceptance

- Bytes independent of BAKE_JOBS (the existing test), the new order's chain depth 4, measured stage times before/after.
- verify passes; map tier with only main's known reds; seam captures looked at by the user.

## Superseded 2026-12-21 by PERF.76

ADR 0322 (the user, 2026-12-11) decided 16-cell tiles in a fixed colour order; the measured proof stays with PERF.76. Audit 2026-12-21, reviewed by Fable.
