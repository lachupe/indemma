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

## Handoff / resume

Updated: 2026-12-16 (CET)
Commit: ticket only (records/loading-1216)
Implemented: nothing yet
Validation: none
Next action: a SHOT ORDER-style request to the laptop agent through the status board
Blockers / unverified: the laptop's availability
