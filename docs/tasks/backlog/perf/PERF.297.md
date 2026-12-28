---
id: "PERF.297"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Same-camera before and after counts and GPU times"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "distance_dial_smoke"
deep_check: "Compare Shire scene primitives and pictures at fixed zooms"
---

# PERF.297 — Shire zoom sweep and scale-aware detail for small plant batches
## Goal and scope

Request: the user, 2026-12-28. “Also study LOD. I created a ticket about scaling not working optimally not so long ago. I suspect LOD also does not use distance properly. When we zoom our just a bit, this means huge distance. many objects fall into the view. our LOD should probably move non-linearly.”
Outcome: compare actual batch scales and a steeper zoom response to current behaviour at fixed cameras. Preserve close detail and readability.
Depends on: PERF.178 landed. PERF.172 concerns generic mesh generation separately.
Constraints: no changes to count budgets, first person, Light kit selection or line lengths. Keep the existing distance dial intact for the comparison.

Fact and owner: level.bias in DrawReach.settle.

## Acceptance

- Compare current, scale-aware, nonlinear and restored baseline at the same camera. Record whole-frame primitives, objects and GPU times.
- Check silhouettes and transitions before adopting a change. Distinguish loaded ranks from visible geometry.
- Check laptop separately through Performance. Avoid global bias changes without evidence.

## Validation

distance_dial_smoke, Shire 1882 matched views and GPU counters. Probe only branch excluded from release.

## Decisions and evidence

Performance confirmed no overlapping zoom sweep on 2026-12-28. Existing PERF.178 uses logarithmic zoom and applies conservative batch shrink. DressingRows starts its largest scale at 1 even if every instance is smaller.

## Handoff / resume

2026-12-28 CET. Probe 34ac0b420e under review. Measurements pending.
