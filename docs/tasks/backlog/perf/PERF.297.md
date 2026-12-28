---
id: "PERF.297"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Improving visuals track"
verification: {"measurement": "Same-camera before and after counts and GPU times"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "distance_dial_smoke"
deep_check: "Compare Shire scene primitives and pictures at fixed zooms"
stage: "in-progress"
branch: "probe/zoom-1228"
worktree: "mume3d-zoom-1228"
stage_note: "Probe only. User requested nonlinear zoom study, 2026-12-28."
assignment: {"session": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "name": "Improving visuals track", "machine": "archalpha", "worktree": "mume3d-zoom-1228", "branch": "probe/zoom-1228", "started": "2026-12-28T01:47:38Z"}
implementers: ["01a2af97-804c-7922-99be-aa7a1a71ddcc", "Improving visuals track"]
review: {"reviewer": "motionreview", "model": "gpt-6-luna", "day": "2026-12-28", "sha": "98197c0461c6", "verdict": "hold", "check": ["dressing_rows_smoke", "distance_dial_smoke"], "measured": "Shire 1882 Full at size 40, 3009762 to 2894677 primitives. Laptop 694069 to 689014. No reliable frame-time win.", "remaining": "Lower crown pops early 078 to 079. Need closer match of silhouette during transitions.", "source": "<storage>/trees794/zoom/scale2.md", "holders": ["motionreview"], "topic": {}, "recorded_by": "01a2af97-804c-7922-99be-aa7a1a71ddcc"}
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

## Note 2026-12-28

Laptop 2026-12-28, probe 1ff575cbe5: no primitive change at sizes 90 and 165, no time difference beyond spread; size 40 was still loading batches, scale_mismatch not zero, for the author to judge. storage/topics/laptop-1228/RESULTS.md

## Note 2026-12-28

Laptop 2026-12-28, second check 98086a5de4, valid: size 40 689,014 primitives (694,069 at stats 42), size 90 no change, no time difference beyond spread. storage/topics/laptop-1228/RESULTS.md

## Note 2026-12-28

Withhold perf/plant-scale-1228 at 98197c0461 despite gate 7/7 plus 12 Python. 101/101 measured Shire pairs gave 1.10–3.95% fewer primitives but a crown near the wheat switches early on 078 to 079. Isolate responsible batch. Prior global curve already logarithmic, additional smoothstep did not earn its cost. See storage/trees794/zoom/motion.html.

## Independent review 2026-12-28 · 98197c0461c6 · motionreview

- reviewer: motionreview
- model: gpt-6-luna
- day: 2026-12-28
- sha: 98197c0461c6
- verdict: hold
- check: dressing_rows_smoke, distance_dial_smoke
- measured: Shire 1882 Full at size 40, 3009762 to 2894677 primitives. Laptop 694069 to 689014. No reliable frame-time win.
- remaining: Lower crown pops early 078 to 079. Need closer match of silhouette during transitions.
- source: <storage>/trees794/zoom/scale2.md
- holders: motionreview
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Note 2026-12-28

HOLD remains. Probe adc7253a77 isolated trees_1119_elm only among 11 model groups at 57.15. 1077 dark pixels candidate, 948 original, 948 with just elm restored, 1077 after reset. Elm accounts for 46623 of 89727 saved primitives at this view. A scratch distant elm at 299 triangles improved offline masks but the 3060 Ti repeat gave 1105 versus 949 at step 078 and 960 both at 079. Do not ship that mesh. 101 pairs, step 045 unmatched object excluded. Keep existing scale and logarithmic zoom. Reconsider smoother crown transitions with measured frame benefit before changing the global policy. Evidence storage/trees794/zoom/elm.html, motion.html and pop.md.
