# 0078 — Triangle caps follow a model's complexity; never decimate, regenerate instead
Status: superseded by 0484
Date: 2026-11-19; restated 2026-11-23   Decided by: the user
Tags: models, meshy, performance   Tickets: FEAT.314

## The user's words
> only 4k? Some structural elements are complex

## Decision
- Caps are proposed per batch by complexity instead of a flat 4k/8k. For the desolation batch: ruined wall modules 8k;
  broken field wall, fallen fence, charred beams, debris heap, burned trunk 6k; collapsed barn, burned house shell 12k.
  Trees: 10k goal, 12k cap. Architectural pieces get fitting counts (2026-11-23).
- Never cut, decimate or remesh a model; a model far over its cap is generated again.

## Why
Complex structural pieces look poor at 4k; since FEAT.314 every model over 200 triangles gets automatic distant levels,
so near counts cost less.

## Consequences
Walls that repeat along sides are measured with the probes after installing.

## Sources
The coordinator's notes, 2026-11-19 and 2026-11-23.
