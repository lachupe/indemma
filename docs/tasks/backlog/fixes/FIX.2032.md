---
id: "FIX.2032"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"
verification: {"scenario": "The tree atlas draws on Compatibility and preserves high-end shader code."}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Shader compilation and differential renderer preprocessing"
deep_check: "Draw actual shaders on Compatibility via shader_compile_smoke@gl_compatibility"
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
stage: "handed-over"
branch: "perf/near-terrain-1227"
worktree: "mume3d-near-terrain-1227"
stage_note: "Tree atlas Compatibility fallback following the failed draw, unchanged Mobile and Forward+ expansions. Pending review and actual draw."
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "machine": "archalpha", "worktree": "mume3d-near-terrain-1227", "branch": "perf/near-terrain-1227", "started": "2026-12-27T08:08:05Z"}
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
