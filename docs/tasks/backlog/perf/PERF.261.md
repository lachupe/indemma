---
id: "PERF.261"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce terrain work on like inputs, keep Mobile below 6000 instructions and preserve near land appearance."}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Mesa Intel land variants and test_land_shader.py"
deep_check: "Compare original and candidate colours and slopes, mixed terrain and road edges, and compile all renderers."
---

# PERF.261 — Simplify near terrain material and road work while preserving the approved land
## Goal and scope

User on 2026-12-27 · “Go ahead. Coordinate with Performance on the freeze. 
Work yourself on simplifying nearby terrain calculations without changing how it looks. Or at least not too much changing
Build, test, land.”

## Acceptance

- Reduce repeated samples or arithmetic on near terrain with a measured compiler comparison. Keep the approved picture and the 6000 instruction gate.
- Preserve layer order, gradient filtering, road joins, slopes, negative elevations and all renderer paths. No bake or startup pacing change.

## Validation

Compare Mesa Intel variants, test_land_shader.py and shader_compile_smoke. Compare original and candidate pixels across material blends, rocks and ways.

## Decisions and evidence

ADR 0553. Reference c7a5ea6b09. Performance owns the freeze investigation on board request 1164d16c6a9a.

## Handoff / resume

Measure alternatives on the same compiler.
