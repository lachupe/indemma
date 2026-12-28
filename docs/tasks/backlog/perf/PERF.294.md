---
id: "PERF.294"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Shaders track"
verification: {"measurement": "Isolate matched cave compilation and keep numerical appearance on GPU"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_compile_smoke"
deep_check: "Stable input pairs, crystal facet smoke, renderer checks"
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "Shaders track"]
stage: "in-progress"
branch: "perf/cache-cave-1228"
worktree: "mume3d-cache-cave-1228"
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-cache-cave-1228", "branch": "perf/cache-cave-1228", "started": "2026-12-28T01:05:22Z"}
---

# PERF.294 — Isolate cave shader compilation changes and reduce redundant crystal hashing
## Goal and scope

User, 2026-12-28

Keep going. Find out why we lose cache reuse on startup and how much we can save there. And investigate that 13.6% cave rock regression. Build, test, land.

Are all the other improvement landed or ready to land?

Outcome: Attribute the change measured during PERF.288, isolate revisions, simplify only proven costs. Keep material indices, crystal variation and gradients.
Depends on: PERF.273 and PERF.281, both on main. Startup evidence goes to PERF.230 and PERF.231.
Fact and owner: crystal facets in cave_shell_top and crystal_facet_smoke.

## Acceptance

- Compare controlled variants of the same shader on the same driver. Report compiler CPU separately from replay.
- Preserve crystal selection, rock blend ties and appearance. Verify affected programs draw.

## Validation

Paired GL timings, numerical comparison, crystal_facet_smoke and shader_compile_smoke.
