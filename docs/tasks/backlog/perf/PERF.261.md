---
id: "PERF.261"
kind: "perf"
status: "needs-verification"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce terrain work on like inputs, keep Mobile below 6000 instructions and preserve near land appearance."}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Mesa Intel land variants and test_land_shader.py"
deep_check: "Compare original and candidate colours and slopes, mixed terrain and road edges, and compile all renderers."
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
landed: "71c06ae5b612 2026-12-27"
landed_work: "007c9877583a"
review: {"reviewer": "Independent Claude Opus 5b0332cf", "model": "Claude Opus 5.6 high", "day": "2026-12-27", "sha": "71c06ae5b6", "verdict": "land", "check": ["test_land_shader.py", "shader_compile_smoke"], "measured": "Near terrain RTX 3060 Ti isolated GPU mean Mobile 14.52 to 12.77 us across 37 tiles and 6 scales. No 8-bit colour changes. Intel 5757 to 5724 instructions. Draws passed all three renderer families including Compatibility after FIX.2032. Gate 2/2.", "source": "storage/perf/near-terrain-1227/review.md", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "landed": "71c06ae5b612 2026-12-27"}
checked: {"measurement": {"condition": "Reduce terrain work on like inputs, keep Mobile below 6000 instructions and preserve near land appearance.", "landed": "71c06ae5b612 2026-12-27", "evidence": "Landed c7a5ea6b09..049c22b380 source identical to tested 007c987758. RTX 3060 Ti isolated near pass Mobile 14.52 to 12.77 us across 37 tiles x 6 scales. Intel Mobile 5757 to 5724 instructions. No eight-bit colour difference in 49545216 comparisons. See storage/perf/near-terrain-1227/results.md, ab3.log, spread/ab3.log, rounded.log and spread/rounded.log."}}
stage: "live"
stage_note: "Missing to close: a review of what landed (1 commit(s) with changes after the judged 71c06ae5b6)"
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
