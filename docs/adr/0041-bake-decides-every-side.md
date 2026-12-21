# 0041 — The bake decides and draws every side, once
Status: accepted
Date: 2026-11-09   Decided by: the user
Tags: bake, sides, architecture   Tickets: FEAT.67

## The user's words
> Bake them, in general all sides are decided and drawn in bake. We try it this way.

> Keep them cave, but add a ticket to add cave variations or props to make caves look like neighboring culture.

## Decision
- Every side, city inner hedges and rock rows included, is decided and drawn by the bake.
- The bake decides once: after-bake logic may move, hide, reshape or open what the bake laid, but never decides again
  from the room words.
- No client-side side drawing except city walls, gates and entrances ([0036](archive/0036-city-draws-its-own-walls.md)), door leaves and
  discovery lighting.
- Caves with no wall kit keep plain cave walls; variations by neighbouring culture are a later ticket. No automatic kit
  inheritance for caves.
- Miniatures take about 90% of their space; the bake lays the rim terrain; neighbours lay terrain, not sides; the
  miniature decides its own sides (ticket).

## Why
One drawer per side; the old client builders get deleted.

## Consequences
Door looks follow the same line ([0042](archive/0042-bake-decides-door-look.md)).

## Sources
The coordinator's notes, 2026-11-09.
