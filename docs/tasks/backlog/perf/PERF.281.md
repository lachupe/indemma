---
id: "PERF.281"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"
verification: {"measurement": "Preserve palette noise values and reduce intermediate code"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_compile_smoke"
deep_check: "GPU float comparisons across signed lattice coordinates and optimized SPIR-V size"
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
stage: "in-progress"
branch: "perf/palette-noise-1227"
worktree: "mume3d-palette-noise-1227"
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "machine": "archalpha", "worktree": "mume3d-palette-noise-1227", "branch": "perf/palette-noise-1227", "started": "2026-12-27T18:52:42Z"}
---

# PERF.281 — Share integer coordinates across palette noise corners
## Goal and scope

User request 2026-12-27

Keep going. Simplify the palette shaders without changing how they look too much. Can we verify those remaining 31 combinations too? And look for the next most expensive shaders. Build, test, land.

Also explain to me - how are you simplifying the pipelines?

Outcome: Reduce the palette detail noise code used in many materials by processing four corners together.
Depends on: None. Independent of PERF.279 palette exposure and replay work.
Constraints: Preserve integer overflow behaviour for negative coordinates, noise seed, interpolation order, visual detail and all renderer paths.
Fact and owner: render.palette_pbr (Palette.shade).

## Acceptance

- Four corners on each of two planes evaluate to the same noise as eight separate hashes on signed coordinates, boundaries and typical scales.
- Optimized fragment code shrinks and the shaders compile.

## Validation

Compare old and new GPU outputs directly. Count optimized intermediate instructions. Run shader_compile_smoke and landing gate.
