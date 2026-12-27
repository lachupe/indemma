---
id: "PERF.261"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"
verification: {"measurement": "Reduce terrain work on like inputs, keep Mobile below 6000 instructions and preserve near land appearance."}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Mesa Intel land variants and test_land_shader.py"
deep_check: "Compare original and candidate colours and slopes, mixed terrain and road edges, and compile all renderers."
review: {"reviewer": "Independent Claude Opus 5b0332cf", "model": "Claude Opus 5.6 high", "day": "2026-12-27", "sha": "71c06ae5b6", "verdict": "land", "check": ["test_land_shader.py", "shader_compile_smoke"], "measured": "Near terrain RTX 3060 Ti isolated GPU mean Mobile 14.52 to 12.77 us across 37 tiles and 6 scales. No 8-bit colour changes. Intel 5757 to 5724 instructions. Draws passed all three renderer families including Compatibility after FIX.2032. Gate 2/2.", "source": "storage/perf/near-terrain-1227/review.md", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
stage: "handed-over"
branch: "perf/near-terrain-1227@007c987758"
worktree: "mume3d-near-terrain-1227"
stage_note: "Reviewed at 71c06ae5b6 unchanged on final tip. Actual draws on three renderers passed after tree repair, gate 2/2. Evidence storage/perf/near-terrain-1227/results.md."
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "machine": "archalpha", "worktree": "mume3d-near-terrain-1227", "branch": "perf/near-terrain-1227@007c987758", "started": "2026-12-27T08:22:35Z"}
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

## Note 2026-12-27

At 71c06ae5b6 isolated GPU spread 37 tiles, 6 scales and three source variants: -11.7% to -12.1%, five road tiles -13.2% to -13.5%, no 8-bit colour differences. Intel 5757 to 5724 instructions. Full timings and caveats storage/perf/near-terrain-1227/results.md. No claim for compile, laptop or whole frames.

## Independent review 2026-12-27 · 71c06ae5b6 · Independent Claude Opus 5b0332cf

- reviewer: Independent Claude Opus 5b0332cf
- model: Claude Opus 5.6 high
- day: 2026-12-27
- sha: 71c06ae5b6
- verdict: land
- check: test_land_shader.py, shader_compile_smoke
- measured: Near terrain RTX 3060 Ti isolated GPU mean Mobile 14.52 to 12.77 us across 37 tiles and 6 scales. No 8-bit colour changes. Intel 5757 to 5724 instructions. Draws passed all three renderer families including Compatibility after FIX.2032. Gate 2/2.
- source: storage/perf/near-terrain-1227/review.md
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac
