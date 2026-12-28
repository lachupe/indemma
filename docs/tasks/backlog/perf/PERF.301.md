---
id: "PERF.301"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Shaders track"
verification: {"measurement": "Per-case Mobile first-use changes with full replay control and alternate order"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_warmup_smoke"
deep_check: "GPU Mobile fixture, unchanged inputs and zero DRAW requests"
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "Shaders track"]
stage: "in-progress"
branch: "docs/mobile-specializations-1228"
worktree: "mume3d-specializations-1228"
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-specializations-1228", "branch": "docs/mobile-specializations-1228", "started": "2026-12-28T12:10:53Z"}
---

# PERF.301 — Attribute the fourteen Mobile specialization requests after replay
## Goal and scope

Request 2026-12-28

> Keep going. Investigate those 14 Mobile specialization requests and see how much faster we can make background replay without slowing down terrain loading. Measure it on the laptop. Build, test, land.
> 
> What is background replay?
> How do you eliminate hidden viewport renders?
> 
> This sounds like very important improvement.

Outcome: distinguish Mobile specializations after the 575-case draw challenge from laptop SURFACE events. PERF.230 covers the laptop replay and terrain timing.
Constraints: ADR 0478, 0536, 0539, 0561. Preserve coverage, no skipped cold inputs or weakened trust.
Fact and owner: start.batch_through, src/runtime/render/compile_wait.gd:through unchanged

## Acceptance

- Identify cases and request class using controlled Mobile Vulkan replay and first-use draws, check order and a full set control.
- Either fix a confirmed replay gap with tests or record why that change would not help.

## Validation

Compare the existing filtered set with the full catalogue and repeated first-use challenges.
