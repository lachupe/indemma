---
id: "FIX.2032"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The tree atlas draws on Compatibility and preserves high-end shader code."}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Shader compilation and differential renderer preprocessing"
deep_check: "Draw actual shaders on Compatibility via shader_compile_smoke@gl_compatibility"
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
landed: "007c9877583a 2026-12-27"
landed_work: "007c9877583a"
review: {"reviewer": "Independent Claude Opus 9fdc65b2", "model": "Claude Opus 5.6 high", "day": "2026-12-27", "sha": "007c987758", "verdict": "land", "check": ["shader_compile_smoke"], "measured": "Compatibility draw on 007c987758 went from two errors to 76 shaders drawn and 177 checks passed. Gate 2/2.", "source": "storage/perf/near-terrain-1227/tree-review.md", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "landed": "007c9877583a 2026-12-27"}
closed: "2026-12-27"
---

# FIX.2032 — Make the distant tree shader compile on Compatibility while retaining alpha compensation
## Goal and scope

The user asked to build, test and land significant shader findings. The three-renderer test for PERF.261 found a separate Compatibility shader failure in the tree atlas. ADR 0031 keeps Compatibility a fallback. Use supported derivatives for the same mip footprint on that path.

## Acceptance

- Draw far_tree_pictures on Compatibility without shader errors and keep the alpha compensation for distant foliage.
- Preserve the native mip query on Mobile and Forward+, the scissor threshold, atlas cells, texture settings and tint.

## Validation

shader_compile_smoke@gl_compatibility fails on c7a5ea6b09 source for the tree shader. Rerun with the fallback, compare the preprocessed high-end paths with the green runs and verify the footprint calculation.

## Decisions and evidence

storage/perf/near-terrain-1227/renderers/shader_compile_smoke@gl_compatibility.log. Unsupported textureQueryLod is the only compile failure.

## Handoff / resume

Fix and rerun Compatibility.

## Independent review 2026-12-27 · 007c987758 · Independent Claude Opus 9fdc65b2

- reviewer: Independent Claude Opus 9fdc65b2
- model: Claude Opus 5.6 high
- day: 2026-12-27
- sha: 007c987758
- verdict: land
- check: shader_compile_smoke
- measured: Compatibility draw on 007c987758 went from two errors to 76 shaders drawn and 177 checks passed. Gate 2/2.
- source: storage/perf/near-terrain-1227/tree-review.md
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac
