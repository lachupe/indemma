---
id: "PERF.288"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"
verification: {"measurement": "Equivalent terrain within float tolerance and fewer redundant samples, with paired compile timings"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_compile_smoke"
deep_check: "Compare GPU outputs, run Intel instruction gate and time cold shader compilation before and after"
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
stage: "in-progress"
branch: "perf/land-reads-1227"
worktree: "mume3d-land-reads-1227"
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "machine": "archalpha", "worktree": "mume3d-land-reads-1227", "branch": "perf/land-reads-1227", "started": "2026-12-27T20:33:43Z"}
---

# PERF.288 — Skip hidden land texture work and measure terrain shader compilation
## Goal and scope

User request 2026-12-27

Keep going. Do we really need all 65 texture reads for land? Simplify land and terrain floor without changing how they look too much. And can we measure how much faster shaders compile now? Build, test, land.

Outcome: Reduce unnecessary terrain reads and arithmetic. Measure compilation on matched inputs, distinguishing static sites, runtime samples and warm replay.
Depends on: da3e28cd31. Compare the earlier palette work separately.
Constraints: Preserve terrain transitions, weather, the atlas marsh mask and Compatibility. Keep the 6000 instruction gate.
Fact and owner: land shader contract PERF.216, LandMaterials.

## Acceptance

- Compare representative near and far, wet and dry and boundary inputs against the existing calculations on GPU.
- Report paired compiler timings with cache treatment, renderer limits and regressions.

## Validation

Intel instruction ceiling, shader_compile_smoke across renderers, paired GPU calculations, landing gate.
