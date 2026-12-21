---
id: "PERF.131"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "The laptop column of the study's section 4 is measured, cold and warm"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "None: a measurement"
deep_check: "The four laptop runs, recorded with their commit"
---

# PERF.131 — Loading study probes on the laptop, cold and warm, to replace the estimates
## Goal and scope

Request: the user, 2026-12-16: "Slow loading of the walls is still an immense issue. And sometimes models." and "Kits, walls, some of the most used models should be preloaded always. Before we release the game as "ready to be played"." The proposal naming this ticket was accepted: "Sounds good, file tickets (see new methods), start first tickets". All four quotes: [the plan](../../../plan/loading-track.md).
Outcome: the study's laptop figures are estimates. Run its probes on the edit machine (Laptop preset, off screen,
balanced power mode): `model_cost_probe.gd` cold and warm, and the walls probe cold and warm, to replace the estimates
of the study's section 4 with measured numbers.
Depends on: PERF.130 (the tour line) is useful but not required.
Constraints: the laptop's limits (one Godot, small batches, balanced mode only; SentinelOne settles first).

Fact and owner: none; measurement only.

## Acceptance

- The laptop column of the study's section 4 is measured: load time of the kits and of every placed model, RAM and
  shared video memory, first wall and walls clear, cold and warm.
- The results are written into the study (indemma-knowledge) with the run conditions.

## Validation

- Fast: none; a measurement.
- Deep: the four runs themselves, recorded with the commit they ran on.

## Decisions and evidence

- Study "Unsure": the laptop factors (2-3x CPU, 8x for a place build) are estimates.


### Laptop run 2026-12-17 (evidence)

The user, 2026-12-17, about this laptop run: "Basically it was lagging a lot, still. Took some 10-20 seconds untol every detail loaded. Froze quite a bit".
Report: storage/perf/laptop-run-2026-12-17-2123.md (laptop, main 65f370d5d1, Godot 4.7.2, Intel ARL iGPU, render scale 0.7, BALANCED power mode, ~10 fps, GPU-bound: gpu p50 88 ms, frame p50 98 / p99 639).
graphics stage 49.9 s, rooms 54.9 s, distant 56.2 s, models 69.0 s (1909 models, 6.6 GB RSS); boot 12.1 s, view 2.1 s. Frame 131 took 43 376 ms (draw 42 981 ms, main thread blocked 43 159 ms on futex), the bulk of the graphics stage. Frame 0 3166 ms (before.other 2310). Frame 703 1386 ms was a disk wait. Waits over the sample: drm_syncobj 9.7 s, futex 4.5 s. Land fill 4.7 s of 2.0 s allowed: PERF.148.

## Handoff / resume

Updated: 2026-12-16 (CET)
Commit: ticket only (records/loading-1216)
Implemented: nothing yet
Validation: none
Next action: a SHOT ORDER-style request to the laptop agent through the status board
Blockers / unverified: the laptop's availability

## Refresh 2026-12-22

Done in part: the figures of 2026-12-17 stand above, and the tour of 090bf57072 gave Loading 93 s with five switches on and 69 s off (docs/plan/performance-track.md). "A request to the laptop" is over. Next: the one combined measurement of the current main that the track lists second.
